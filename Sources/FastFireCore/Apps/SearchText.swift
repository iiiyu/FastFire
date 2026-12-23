import Foundation

/// Text prepared for matching: folded, and split where a person would see a new word.
///
/// UTF-16 arrays rather than `String`, because comparing `Character`s is too slow to do for
/// every app on every keystroke.
struct SearchText: Equatable, Sendable {
    /// The parts between separators: "Visual Studio" → "visual", "studio".
    let tokens: [[UInt16]]
    /// The tokens, further split at case, digit and ideograph boundaries: "QuickTime" → "quick", "time".
    let words: [[UInt16]]
    /// All words without anything in between.
    let compact: [UInt16]
    /// The offset in `compact` at which each word starts.
    let wordStarts: [Int]

    init(_ raw: String) {
        let tokenWords = Self.tokens(in: raw).map { token in
            Self.words(in: token).map(Self.folded).filter { !$0.isEmpty }
        }
        tokens = tokenWords.map { Array($0.joined()) }.filter { !$0.isEmpty }
        words = tokenWords.flatMap { $0 }
        compact = Array(words.joined())

        var starts: [Int] = []
        var offset = 0
        for word in words {
            starts.append(offset)
            offset += word.count
        }
        wordStarts = starts
    }

    var isEmpty: Bool { compact.isEmpty }

    static func tokens(in raw: String) -> [String] {
        raw.filter { !apostrophes.contains($0) }
            .split(whereSeparator: isSeparator)
            .map(String.init)
    }

    static func words(in token: String) -> [String] {
        let characters = Array(token)
        var words: [String] = []
        var word = ""
        for index in characters.indices {
            if !word.isEmpty, isBoundary(before: index, in: characters) {
                words.append(word)
                word = ""
            }
            word.append(characters[index])
        }
        if !word.isEmpty { words.append(word) }
        return words
    }

    static func folded(_ text: String) -> [UInt16] {
        let folded = text.folding(
            options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
            locale: nil
        )
        return Array(folded.precomposedStringWithCanonicalMapping.utf16)
    }

    private static let apostrophes: Set<Character> = ["'", "’", "‘"]

    /// Symbols such as "+" are not separators, so that "c++" or "1+1" only match literally.
    private static func isSeparator(_ character: Character) -> Bool {
        character.isWhitespace || character.isPunctuation && !"%*#@".contains(character)
    }

    private static func isBoundary(before index: Int, in characters: [Character]) -> Bool {
        let previous = characters[index - 1]
        let current = characters[index]
        if previous.isIdeographic || current.isIdeographic { return true }
        if previous.isNumber != current.isNumber { return true }
        guard current.isUppercase else { return false }
        if previous.isLowercase { return true }
        // The last capital of a run starts the next word: "VLCPlayer" → "VLC", "Player".
        let next = index + 1
        return previous.isUppercase && next < characters.count && characters[next].isLowercase
    }
}

extension Character {
    var isIdeographic: Bool {
        unicodeScalars.first?.properties.isIdeographic ?? false
    }
}
