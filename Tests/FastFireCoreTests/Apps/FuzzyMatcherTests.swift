import Testing
@testable import FastFireCore

struct FuzzyMatcherTests {
    private typealias Tier = FuzzyMatcher.Tier

    @Test(arguments: [
        ("safari", "Safari", FuzzyMatcher.Tier.exact),
        ("we chat", "WeChat", .exact),
        ("visualstudiocode", "Visual Studio Code", .exact),
        ("cafe", "Café", .exact),
        ("CAFÉ", "cafe", .exact),
        ("ｓａｆａｒｉ", "Safari", .exact),
        ("微信", "微信", .exact),
        ("saf", "Safari", .prefix),
        ("visual st", "Visual Studio Code", .prefix),
        ("code", "Visual Studio Code", .wordPrefix),
        ("studio c", "Visual Studio Code", .wordPrefix),
        ("time", "QuickTime Player", .wordPrefix),
        ("password", "1Password", .wordPrefix),
        ("信", "微信", .wordPrefix),
        ("vsc", "Visual Studio Code", .abbreviation),
        ("vscode", "Visual Studio Code", .abbreviation),
        ("qtp", "QuickTime Player", .abbreviation),
        ("1p", "1Password", .prefix),
        ("sc", "Visual Studio Code", .abbreviation),
        ("code visual", "Visual Studio Code", .scatteredWords),
        ("chrome dev", "Google Chrome Dev", .wordPrefix),
        ("google dev", "Google Chrome Dev", .scatteredWords),
        ("shop", "Photoshop", .substring),
        ("spfy", "Spotify", .subsequence),
        ("chrm", "Google Chrome", .subsequence),
        ("phtoshop", "Adobe Photoshop", .subsequence),
    ])
    func matchesInTier(query: String, candidate: String, tier: FuzzyMatcher.Tier) throws {
        let score = try #require(FuzzyMatcher.score(query: query, candidate: candidate))
        #expect((tier.rawValue..<tier.rawValue + 100).contains(score))
    }

    @Test(arguments: [
        ("", "Safari"),
        ("   ", "Safari"),
        ("a", ""),
        ("", ""),
        ("safarii", "Safari"),
        ("xyz", "Safari"),
        ("ar", "Safari"),
        ("hego", "The Good App"),
        ("sfr", "Safari"),
        ("vlde", "Visual Studio Code"),
        ("cat", "ChatGPT"),
        ("term", "Telegram"),
        ("1+1", "11 Eleven"),
        ("c++", "Calculator"),
        ("天气", "天天空气"),
        ("chrome chrome", "Google Chrome"),
    ])
    func rejects(query: String, candidate: String) {
        #expect(FuzzyMatcher.score(query: query, candidate: candidate) == nil)
    }

    @Test(arguments: [
        "how to cook rice", "weather", "news today", "what is love", "translate", "pizza near me",
        "github.com", "12*7", "best laptop 2026", "怎么做饭",
    ])
    func leavesWebSearchesAlone(query: String) {
        let names = [
            "Safari", "Visual Studio Code", "Google Chrome Dev", "System Settings", "Xcode",
            "Activity Monitor", "Wireless Diagnostics", "Karabiner-EventViewer", "QuickTime Player",
            "Folder Actions Setup", "Android Studio", "1Password", "网易云音乐", "微信",
        ]
        #expect(names.filter { FuzzyMatcher.score(query: query, candidate: $0) != nil } == [])
    }

    @Test(arguments: [
        ("note", "Notes", "Notes Extended"),
        ("chrome", "Google Chrome", "My Google Chrome"),
        ("chrome", "Google Chrome", "Google Chrome Dev"),
    ])
    func prefersCloserMatchesWithinTier(query: String, better: String, worse: String) throws {
        let betterScore = try #require(FuzzyMatcher.score(query: query, candidate: better))
        let worseScore = try #require(FuzzyMatcher.score(query: query, candidate: worse))
        #expect(betterScore > worseScore)
    }

    @Test func keepsVeryLongNamesWithinTier() throws {
        let name = "Prefix " + String(repeating: "word ", count: 100)
        let score = try #require(FuzzyMatcher.score(query: "prefix", candidate: name))
        #expect(score >= Tier.prefix.rawValue)
    }

    @Test(arguments: [("shop", "Photoshop"), ("spfy", "Spotify")])
    func strictMatchingIgnoresLooseMatches(query: String, candidate: String) {
        let score = FuzzyMatcher.score(
            query: SearchText(query),
            candidate: SearchText(candidate),
            strictly: true
        )
        #expect(score == nil)
    }

    @Test(arguments: [
        ("vsc", true), ("visc", true), ("vstudc", true), ("vs", true),
        ("vc", false), ("svc", false), ("vscx", false), ("vscodes", false),
    ])
    func recognizesAbbreviations(query: String, expected: Bool) {
        let words = SearchText("Visual Studio Code").words
        #expect(FuzzyMatcher.isAbbreviation(Array(query.utf16), of: words[...]) == expected)
    }

    @Test func triesShorterPrefixesOfAWord() {
        // "ab" could take both letters of the first word, but then "c" would not fit.
        let words = SearchText("abc bcd").words
        #expect(FuzzyMatcher.isAbbreviation(Array("abcd".utf16), of: words[...]))
    }

    @Test(arguments: [
        ("chrm", "chrome", true), ("tlgrm", "telegram", true),
        ("crm", "chrome", false), ("hrom", "chrome", false),
        ("abcd", "axxbxxcxxd", false), ("chmr", "chrome", false),
    ])
    func recognizesDenseSubsequences(query: String, word: String, expected: Bool) {
        #expect(FuzzyMatcher.isDenseSubsequence(Array(query.utf16), of: Array(word.utf16)) == expected)
    }

    @Test @MainActor func usageCannotLiftPoorMatchesAboveGoodOnes() {
        let boost = UsageStore.maximumBoost
        let best = { (tier: Tier) in tier.rawValue + 99 + boost }
        #expect(best(.prefix) < Tier.exact.rawValue)
        #expect(best(.substring) < Tier.abbreviation.rawValue)
        #expect(best(.subsequence) < Tier.scatteredWords.rawValue)
    }
}
