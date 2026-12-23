import Foundation
import Testing
@testable import FastFireCore

private struct StubDictionary: DictionaryLookingUp {
    var definitions: [String: String] = [:]

    func definition(of term: String) -> String? {
        definitions[term]
    }
}

@MainActor
struct DictionaryProviderTests {
    private let provider = DictionaryProvider(dictionary: StubDictionary(definitions: [
        "cat": "cat | kat | noun 1 a small pet. 2 a wild animal.",
        "苹果": "苹果 píngguǒ 名 一种水果。",
        "blank": "  \n",
    ]))

    @Test(arguments: ["", "  ", "\n"])
    func blankQueryHasNoResults(query: String) {
        #expect(provider.results(for: query).isEmpty)
    }

    @Test(arguments: ["cat", "  cat\n"])
    func foundWordShowsItsDefinition(query: String) throws {
        let url = try #require(URL(string: "dict://cat"))
        #expect(provider.results(for: query) == [
            SearchResult(
                id: "dictionary",
                title: "cat",
                subtitle: "noun 1 a small pet. 2 a wild animal.",
                icon: .symbol("character.book.closed"),
                detail: "cat | kat |\nnoun\n1 a small pet.\n2 a wild animal.",
                action: .openURL(url)
            )
        ])
    }

    @Test func findsChineseWords() throws {
        let result = try #require(provider.results(for: "苹果").first)
        let url = try #require(URL(string: "dict://%E8%8B%B9%E6%9E%9C"))
        #expect(result.subtitle == "名 一种水果。")
        #expect(result.action == .openURL(url))
    }

    @Test(arguments: ["zzqx", "blank"])
    func missingDefinitionOffersDictionaryApp(term: String) throws {
        let results = provider.results(for: " \(term) ")
        let result = try #require(results.first)
        let url = try #require(URL(string: "dict://\(term)"))
        #expect(results.count == 1)
        #expect(result.id == "dictionary:none")
        #expect(result.title == "No definition found for “\(term)”")
        #expect(result.detail == nil)
        #expect(result.action == .openURL(url))
    }

    @Test(arguments: [
        ("hello", "dict://hello"),
        ("hello world", "dict://hello%20world"),
        ("and/or?", "dict://and%2For%3F"),
        ("你好", "dict://%E4%BD%A0%E5%A5%BD"),
    ])
    func dictionaryAppURLEncodesTerm(term: String, expected: String) {
        #expect(DictionaryProvider.dictionaryAppURL(for: term)?.absoluteString == expected)
    }

    @Test(arguments: [
        ("define apple", "apple"),
        ("DEFINE Apple", "Apple"),
        ("dict apple", "apple"),
        ("def  ice cream ", "ice cream"),
        ("  define apple", "apple"),
        ("词典 苹果", "苹果"),
        ("查词 苹果", "苹果"),
        ("字典 苹果", "苹果"),
        ("词典　苹果", "苹果"),
    ])
    func inlineTermFollowsKeyword(query: String, term: String) {
        #expect(DictionaryProvider.inlineTerm(in: query) == term)
    }

    @Test(arguments: ["", "define", "define ", "def   ", "defined apple", "default x", "apple", "词典苹果", "my dict x"])
    func otherQueriesHaveNoInlineTerm(query: String) {
        #expect(DictionaryProvider.inlineTerm(in: query) == nil)
    }
}

// Whether a word is found depends on the dictionaries installed, so only nonsense is tested.
@Test(arguments: ["", "zzqxjvkw"])
func systemDictionaryDoesNotFindNonsense(term: String) {
    #expect(SystemDictionary().definition(of: term) == nil)
}
