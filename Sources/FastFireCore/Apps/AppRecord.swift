import Foundation

/// An installed application.
public struct AppRecord: Equatable, Sendable {
    public let url: URL
    /// The localized name, as Finder shows it.
    public let name: String
    /// Other names the app can be found by, such as its file name or English name.
    public let aliases: [String]
    public let bundleIdentifier: String?

    private let nameText: SearchText
    private let aliasTexts: [SearchText]
    private let pinyinTexts: [SearchText]

    public init(url: URL, name: String, aliases: [String] = [], bundleIdentifier: String? = nil) {
        self.url = url
        self.name = name
        self.aliases = aliases
        self.bundleIdentifier = bundleIdentifier
        nameText = SearchText(name)
        aliasTexts = aliases.map { SearchText($0) }
        pinyinTexts = ([name] + aliases).compactMap(Pinyin.syllables).map { SearchText($0) }
    }

    /// The best score over all names, or nil if none matches.
    func score(for query: SearchText) -> Int? {
        let nameScore = FuzzyMatcher.score(query: query, candidate: nameText)
        let aliasScores = aliasTexts.map { FuzzyMatcher.score(query: query, candidate: $0) }
        // Syllables are so short that a loose match would find almost anything.
        let pinyinScores = pinyinTexts.map {
            FuzzyMatcher.score(query: query, candidate: $0, strictly: true)
        }
        let hiddenScore = (aliasScores + pinyinScores).compactMap { $0 }.max()
        return [nameScore, hiddenScore.map { $0 - Self.hiddenNamePenalty }].compactMap { $0 }.max()
    }

    /// Between equal matches, prefer the one the user can see.
    private static let hiddenNamePenalty = 20
}
