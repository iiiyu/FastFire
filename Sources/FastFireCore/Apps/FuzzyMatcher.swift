/// Scores how well a query matches a name.
///
/// Deliberately strict: when no app matches, the launcher offers a web search instead, so an
/// accidental match is worse than none.
public enum FuzzyMatcher {
    /// Returns a score that is higher for better matches, or nil if there is no match.
    public static func score(query: String, candidate: String) -> Int? {
        score(query: SearchText(query), candidate: SearchText(candidate))
    }

    /// The base score of each kind of match. Bonuses within a tier stay below 100.
    enum Tier: Int, CaseIterable {
        case subsequence = 200
        case substring = 400
        case scatteredWords = 600
        case abbreviation = 700
        case wordPrefix = 800
        case prefix = 900
        /// Far enough above the others that a usage boost cannot overtake it.
        case exact = 1200
    }

    /// With `strictly`, only matches that start at a word boundary count.
    static func score(query: SearchText, candidate: SearchText, strictly: Bool = false) -> Int? {
        guard !query.isEmpty, query.compact.count <= candidate.compact.count else { return nil }
        if query.compact == candidate.compact { return Tier.exact.rawValue }

        guard let match = wordMatch(query, candidate)
            ?? (strictly ? nil : looseMatch(query, candidate))
        else { return nil }
        return match.tier.rawValue + bonus(startingAt: match.word, query: query, candidate: candidate)
    }

    private typealias Match = (tier: Tier, word: Int)

    private static func wordMatch(_ query: SearchText, _ candidate: SearchText) -> Match? {
        if let word = firstWord(startingWith: query.compact, in: candidate) {
            return (word == 0 ? .prefix : .wordPrefix, word)
        }
        if let word = candidate.words.indices.first(where: {
            isAbbreviation(query.compact, of: candidate.words[$0...])
        }) {
            return (.abbreviation, word)
        }
        return containsWords(query.tokens, in: candidate) ? (.scatteredWords, 0) : nil
    }

    private static func looseMatch(_ query: SearchText, _ candidate: SearchText) -> Match? {
        guard query.tokens.count == 1, let token = query.tokens.first else { return nil }
        if token.count >= 3, candidate.tokens.contains(where: { contains(token, in: $0) }) {
            return (.substring, 0)
        }
        return candidate.tokens.contains { isDenseSubsequence(token, of: $0) } ? (.subsequence, 0) : nil
    }

    /// Prefers matches near the start and names with little left over.
    private static func bonus(startingAt word: Int, query: SearchText, candidate: SearchText) -> Int {
        let leftover = candidate.compact.count - query.compact.count
        return 99 - min(leftover, 60) - min(word * 5, 30)
    }

    private static func firstWord(startingWith query: [UInt16], in candidate: SearchText) -> Int? {
        candidate.wordStarts.firstIndex { candidate.compact[$0...].starts(with: query) }
    }

    /// Whether the query consists of prefixes of consecutive words: "vsc" or "vscode" for
    /// "Visual Studio Code".
    static func isAbbreviation(_ query: [UInt16], of words: ArraySlice<[UInt16]>) -> Bool {
        var ends: Set<Int> = [0]
        for word in words {
            var nextEnds: Set<Int> = []
            for start in ends {
                let shared = zip(query[start...], word).prefix { $0 == $1 }.count
                if shared > 0 { nextEnds.formUnion(start + 1...start + shared) }
            }
            if nextEnds.contains(query.count) { return true }
            if nextEnds.isEmpty { return false }
            ends = nextEnds
        }
        return false
    }

    /// Whether every token starts a different word, in any order: "code visual".
    private static func containsWords(_ tokens: [[UInt16]], in candidate: SearchText) -> Bool {
        guard tokens.count > 1, tokens.count <= candidate.words.count else { return false }
        var starts = candidate.wordStarts
        // Longest first, so that a short token does not take the only word a longer one fits.
        for token in tokens.sorted(by: { $0.count > $1.count }) {
            guard let index = starts.firstIndex(where: {
                candidate.compact[$0...].starts(with: token)
            }) else { return false }
            starts.remove(at: index)
        }
        return true
    }

    private static func contains(_ needle: [UInt16], in haystack: [UInt16]) -> Bool {
        guard needle.count <= haystack.count else { return false }
        return (0...haystack.count - needle.count).contains {
            haystack[$0...].starts(with: needle)
        }
    }

    /// Whether the query is the word with a few letters left out: "chrm" for "chrome".
    static func isDenseSubsequence(_ query: [UInt16], of word: [UInt16]) -> Bool {
        guard query.count >= 4, query.count * 2 > word.count, query.first == word.first else {
            return false
        }
        var remaining = query[...]
        for unit in word where unit == remaining.first {
            remaining.removeFirst()
        }
        return remaining.isEmpty
    }
}
