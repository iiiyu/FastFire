import Testing
@testable import FastFireCore

@MainActor
private final class StubProvider: ResultProvider {
    let id: String
    var isEmpty: Bool
    var detail: String?
    private(set) var queries: [String] = []

    init(_ id: String, isEmpty: Bool = false) {
        self.id = id
        self.isEmpty = isEmpty
    }

    func results(for query: String) -> [SearchResult] {
        queries.append(query)
        guard !isEmpty else { return [] }
        return [SearchResult(id: id, title: id, icon: .symbol("star"), detail: detail, action: .copyText(query))]
    }
}

@MainActor
struct SearchCoordinatorTests {
    private let calculator = StubProvider("calculator", isEmpty: true)
    private let apps = StubProvider("apps")
    private let commands = StubProvider("commands", isEmpty: true)
    private let web = StubProvider("web")
    private let clipboard = StubProvider("clipboard")
    private let dictionary = StubProvider("dictionary")

    private func ids(_ query: String, in mode: LauncherMode = .root) -> [String] {
        SearchCoordinator(providers: .init(
            calculator: calculator, apps: apps, commands: commands,
            webSearch: web, clipboard: clipboard, dictionary: dictionary
        )).results(for: query, in: mode).map(\.id)
    }

    @Test func appsComeBeforeWebSearch() {
        #expect(ids("safari") == ["apps", "web"])
    }

    @Test func webSearchIsFirstWhenNothingElseMatches() {
        apps.isEmpty = true
        #expect(ids("how to cook rice") == ["web"])
    }

    @Test func calculationComesFirst() {
        calculator.isEmpty = false
        commands.isEmpty = false
        #expect(ids("1+1") == ["calculator", "apps", "commands", "web"])
    }

    @Test func failedInlineDefinitionLeavesWebSearchFirst() {
        apps.isEmpty = true
        #expect(ids("def leppard") == ["web"])
    }

    @Test func inlineDefinitionLooksUpOnlyTheTerm() {
        dictionary.detail = "A greeting."
        #expect(ids("define hello") == ["dictionary", "apps", "web"])
        #expect(dictionary.queries == ["hello"])
    }

    @Test func rootQueriesAreTrimmed() {
        _ = ids("  safari ")
        #expect(apps.queries == ["safari"])
    }

    @Test(arguments: [(LauncherMode.clipboard, "clipboard"), (.dictionary, "dictionary")])
    func otherModesUseOneProvider(mode: LauncherMode, expected: String) {
        #expect(ids("x", in: mode) == [expected])
        #expect(apps.queries.isEmpty)
        #expect(web.queries.isEmpty)
    }
}
