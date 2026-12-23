import Foundation
import Testing
@testable import FastFireCore

@MainActor
private final class SpyWorkspace: WorkspaceOpening {
    private(set) var launched: [URL] = []
    private(set) var opened: [URL] = []

    func openApplication(at url: URL) { launched.append(url) }
    func openURL(_ url: URL) { opened.append(url) }
}

@MainActor
private final class SettingsSpy {
    var openCount = 0
}

@MainActor
struct ActionPerformerTests {
    private let suite: TemporaryDefaults
    private let pasteboard = FakePasteboard()
    private let workspace = SpyWorkspace()
    private let store = ClipboardStore(fileURL: nil)
    private let settings = SettingsSpy()
    private let usage: UsageStore
    private let performer: ActionPerformer

    init() throws {
        suite = try TemporaryDefaults()
        usage = UsageStore(defaults: suite.defaults)
        performer = ActionPerformer(
            workspace: workspace,
            usage: usage,
            clipboardStore: store,
            clipboardWriter: ClipboardWriter(store: store, pasteboard: pasteboard),
            openSettings: { [settings] in settings.openCount += 1 }
        )
    }

    @Test func launchingAnAppRecordsItsUse() {
        let url = URL(filePath: "/Applications/Example.app")
        #expect(performer.perform(.launchApp(url)) == .dismiss)
        #expect(workspace.launched == [url])
        #expect(usage.boost(for: url) > 0)
    }

    @Test func opensURLs() throws {
        let url = try #require(URL(string: "https://example.com"))
        #expect(performer.perform(.openURL(url)) == .dismiss)
        #expect(workspace.opened == [url])
    }

    @Test func copiesText() {
        #expect(performer.perform(.copyText("42")) == .dismiss)
        #expect(pasteboard.written == [.text("42")])
    }

    @Test func copiesAClipboardItem() throws {
        store.add(.text("hello"), sourceApp: nil, at: Date())
        let id = try #require(store.items.first?.id)
        #expect(performer.perform(.copyClipboardItem(id)) == .dismiss)
        #expect(pasteboard.written == [.text("hello")])
    }

    @Test func refreshesWhenTheClipboardItemIsGone() {
        #expect(performer.perform(.copyClipboardItem(UUID())) == .refresh)
    }

    @Test func deletesAClipboardItem() throws {
        store.add(.text("secret"), sourceApp: nil, at: Date())
        let id = try #require(store.items.first?.id)
        #expect(performer.perform(.deleteClipboardItem(id)) == .refresh)
        #expect(store.items.isEmpty)
    }

    @Test func opensSettings() {
        #expect(performer.perform(.openSettings) == .dismiss)
        #expect(settings.openCount == 1)
    }

    @Test(arguments: LauncherMode.allCases)
    func entersModes(mode: LauncherMode) {
        #expect(performer.perform(.enterMode(mode)) == .changeMode(mode))
    }
}
