import Foundation
import Testing
@testable import FastFireCore

@MainActor
struct ClipboardWriterTests {
    private let pasteboard = FakePasteboard()
    private let store = ClipboardStore(fileURL: nil)
    private let writer: ClipboardWriter

    init() {
        writer = ClipboardWriter(store: store, pasteboard: pasteboard, now: { .reference + 60 })
    }

    @Test func copiesAndRecordsText() {
        writer.copy(text: "42")
        #expect(pasteboard.written == [.text("42")])
        #expect(store.items.map(\.content) == [.text("42")])
        #expect(store.items.first?.sourceApp == "FastFire")
        #expect(store.items.first?.copiedAt == .reference + 60)
    }

    @Test func copiesButDoesNotRecordBlankText() {
        writer.copy(text: " ")
        #expect(pasteboard.written == [.text(" ")])
        #expect(store.items.isEmpty)
    }

    @Test(arguments: [.text("a"), .files([URL(filePath: "/tmp/a")])] as [ClipboardItem.Content])
    func copyingItemMovesItToTop(content: ClipboardItem.Content) throws {
        store.add(content, sourceApp: "Safari", at: .reference)
        store.add(.text("other"), sourceApp: nil, at: .reference)
        let id = try #require(store.items.last).id
        #expect(writer.copy(itemID: id))
        #expect(pasteboard.written == [content])
        #expect(store.items.first == ClipboardItem(
            id: id, content: content, copiedAt: .reference + 60, sourceApp: "Safari"
        ))
    }

    @Test func unknownItemLeavesPasteboardAlone() {
        #expect(!writer.copy(itemID: UUID()))
        #expect(pasteboard.written.isEmpty)
    }

    @Test func reportsFailureToWrite() throws {
        store.add(.text("a"), sourceApp: nil, at: .reference)
        pasteboard.acceptsWrites = false
        #expect(!writer.copy(itemID: try #require(store.items.first).id))
        #expect(store.items.first?.copiedAt == .reference)
    }
}
