import Testing
@testable import FastFireCore

@MainActor
struct CommandProviderTests {
    private func ids(_ query: String) -> [String] {
        CommandProvider().results(for: query).map(\.id)
    }

    @Test(arguments: ["", "  "])
    func blankQueryListsAllCommands(query: String) {
        #expect(ids(query) == ["command:clipboard", "command:dictionary", "command:settings"])
    }

    @Test(arguments: ["cl", "Clipboard", "clipboard history", "剪贴", "粘贴板", " CB "])
    func findsClipboard(query: String) {
        #expect(ids(query) == ["command:clipboard"])
    }

    @Test(arguments: ["dict", "Define", "look up", "词典", "查词"])
    func findsDictionary(query: String) {
        #expect(ids(query) == ["command:dictionary"])
    }

    @Test(arguments: ["settings", "Pref", "fastfire", "设置"])
    func findsSettings(query: String) {
        #expect(ids(query) == ["command:settings"])
    }

    @Test(arguments: ["c", "d", "safari", "clipboards"])
    func ignoresOtherQueries(query: String) {
        #expect(ids(query).isEmpty)
    }

    @Test func commandsEnterTheirMode() {
        #expect(CommandProvider().results(for: "").map(\.action) == [
            .enterMode(.clipboard), .enterMode(.dictionary), .openSettings,
        ])
    }
}
