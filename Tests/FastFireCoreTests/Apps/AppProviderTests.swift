import Foundation
import Testing
@testable import FastFireCore

@MainActor
struct AppProviderTests {
    private let suite: TemporaryDefaults
    private let usage: UsageStore

    init() throws {
        suite = try TemporaryDefaults()
        usage = UsageStore(defaults: suite.defaults)
    }

    private func makeProvider(_ apps: [AppRecord], limit: Int = 8) async -> AppProvider {
        let index = AppIndex(folders: []) { apps }
        await index.refresh()
        return AppProvider(index: index, usage: usage, limit: limit)
    }

    @Test func describesApp() async {
        let app = AppRecord.stub("Terminal", in: "/System/Applications/Utilities")
        let results = await makeProvider([app]).results(for: "term")
        #expect(results == [SearchResult(
            id: "app:/System/Applications/Utilities/Terminal.app",
            title: "Terminal",
            subtitle: "Applications › Utilities",
            icon: .file(app.url),
            action: .launchApp(app.url)
        )])
    }

    @Test func showsIconOfLinkedApp() async throws {
        let folder = try TemporaryFolder()
        let target = try folder.makeApp("Target.app")
        try folder.link("Link.app", to: target)
        let link = AppRecord(url: folder.url.appending(path: "Link.app"), name: "Link")

        let result = try #require(await makeProvider([link]).results(for: "link").first)
        guard case .file(let icon) = result.icon else {
            Issue.record("Expected a file icon")
            return
        }
        #expect(icon.path == target.path)
        #expect(result.action == .launchApp(link.url))
    }

    @Test func ranksBetterMatchesFirst() async {
        let provider = await makeProvider([.stub("Barcode"), .stub("Xcode Beta"), .stub("Code Runner"), .stub("Code")])
        #expect(provider.results(for: "code").map(\.title) == ["Code", "Code Runner", "Barcode", "Xcode Beta"])
    }

    @Test func usageReordersSimilarMatches() async {
        let slack = AppRecord.stub("Slack")
        let provider = await makeProvider([.stub("Safari"), slack])
        #expect(provider.results(for: "s").map(\.title) == ["Slack", "Safari"])
        usage.recordLaunch(of: URL(filePath: "/Applications/Safari.app"))
        #expect(provider.results(for: "s").map(\.title) == ["Safari", "Slack"])
    }

    @Test func usageNeverBeatsExactMatch() async {
        let runner = AppRecord.stub("Code Runner")
        for _ in 0..<1000 { usage.recordLaunch(of: runner.url) }
        let provider = await makeProvider([runner, .stub("Code")])
        #expect(provider.results(for: "code").map(\.title) == ["Code", "Code Runner"])
    }

    @Test(arguments: ["", "  "])
    func suggestsMostUsedAppsWithoutQuery(query: String) async {
        let mail = AppRecord.stub("Mail"), music = AppRecord.stub("Music")
        let provider = await makeProvider([mail, music, .stub("Maps")])
        #expect(provider.results(for: query) == [])

        [mail, music, music].forEach { usage.recordLaunch(of: $0.url) }
        usage.recordLaunch(of: URL(filePath: "/Applications/Uninstalled.app"))
        #expect(provider.results(for: query).map(\.title) == ["Music", "Mail"])
    }

    @Test(arguments: ["how to cook rice", "--", "zzz"])
    func returnsNothingWithoutMatch(query: String) async {
        let provider = await makeProvider([.stub("Safari"), .stub("Code")])
        #expect(provider.results(for: query) == [])
    }

    @Test(arguments: [(3, 3), (0, 0), (-1, 0), (99, 10)])
    func limitsResults(limit: Int, expected: Int) async {
        let provider = await makeProvider((0..<10).map { .stub("App \($0)") }, limit: limit)
        #expect(provider.results(for: "app").count == expected)
    }

    @Test(arguments: [
        ("/Applications/A.app", "Applications"),
        ("/Applications/Setapp/A.app", "Applications › Setapp"),
        ("/System/Applications/A.app", "Applications"),
        ("/System/Cryptexes/App/System/Applications/Safari.app", "Applications"),
        ("/System/Library/CoreServices/Finder.app", "System"),
        ("/System/Library/CoreServices/Applications/A.app", "System"),
        ("/Users/me/Applications/A.app", "~/Applications"),
        ("/Users/me/A.app", "~"),
        ("/Users/meg/A.app", "/Users/meg"),
        ("/ApplicationsOld/A.app", "/ApplicationsOld"),
    ])
    func describesLocation(path: String, expected: String) {
        let location = AppLocation.description(of: URL(filePath: path), home: URL(filePath: "/Users/me"))
        #expect(location == expected)
    }
}
