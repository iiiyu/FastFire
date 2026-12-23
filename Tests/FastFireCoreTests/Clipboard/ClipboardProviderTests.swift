import Foundation
import Testing
@testable import FastFireCore

@MainActor
struct ClipboardProviderTests {
    private let store = ClipboardStore(fileURL: nil)
    private let provider: ClipboardProvider

    init() {
        provider = ClipboardProvider(store: store, now: { .reference })
    }

    private func add(_ texts: String...) {
        for text in texts { store.add(.text(text), sourceApp: nil, at: .reference) }
    }

    private func titles(for query: String) -> [String] {
        provider.results(for: query).map(\.title)
    }

    @Test func emptyHistoryHasNoResults() {
        #expect(titles(for: "").isEmpty)
    }

    @Test(arguments: ["", "  "])
    func blankQueryListsAllNewestFirst(query: String) {
        add("a", "b", "c")
        #expect(titles(for: query) == ["c", "b", "a"])
    }

    @Test func allTermsMustMatch() {
        add("Red Apple", "green apple", "red car")
        #expect(titles(for: "APPLE red") == ["Red Apple"])
        #expect(titles(for: "äpple") == ["green apple", "Red Apple"])
        #expect(titles(for: "banana").isEmpty)
    }

    @Test func findsFilesByPath() {
        store.add(.files([URL(filePath: "/tmp/Invoices/März.pdf")]), sourceApp: nil, at: .reference)
        #expect(titles(for: "marz invoices") == ["März.pdf"])
    }

    @Test func describesItem() throws {
        store.add(.text("a\nb"), sourceApp: "Safari", at: .reference - 300)
        let id = try #require(store.items.first).id
        #expect(provider.results(for: "") == [
            SearchResult(
                id: "clipboard:\(id.uuidString)",
                title: "a b",
                subtitle: "Safari · 5 minutes ago",
                icon: .symbol("doc.text"),
                detail: "a\nb",
                action: .copyClipboardItem(id),
                deleteAction: .deleteClipboardItem(id)
            ),
        ])
    }

    @Test func omitsUnknownSourceApp() {
        add("a")
        #expect(provider.results(for: "").first?.subtitle == "Just now")
    }

    @Test(arguments: [
        (-10, "Just now"), (0, "Just now"), (59, "Just now"),
        (60, "1 minute ago"), (7200, "2 hours ago"), (86400 * 3, "3 days ago"),
    ])
    func relativeTime(age: TimeInterval, expected: String) {
        #expect(provider.relativeTime(from: .reference - age, to: .reference) == expected)
    }

    @Test func reflectsStoreChanges() throws {
        add("a", "b")
        #expect(titles(for: "") == ["b", "a"])
        store.delete(id: try #require(store.items.first).id)
        #expect(titles(for: "") == ["a"])
        add("c")
        #expect(titles(for: "") == ["c", "a"])
        store.clear()
        #expect(titles(for: "").isEmpty)
    }
}
