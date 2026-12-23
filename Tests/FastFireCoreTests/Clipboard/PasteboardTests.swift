import AppKit
import Testing
@testable import FastFireCore

/// Uses private pasteboards, never the general one.
@MainActor
struct PasteboardTests {
    private func withPasteboard(_ body: (NSPasteboard) throws -> Void) rethrows {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        try body(pasteboard)
    }

    @Test func emptyPasteboard() {
        withPasteboard {
            $0.clearContents()
            #expect($0.availableTypes.isEmpty)
            #expect($0.readText() == nil)
            #expect($0.readFileURLs().isEmpty)
        }
    }

    @Test func writesText() {
        withPasteboard {
            let changeCount = $0.changeCount
            #expect($0.write(.text("héllo\n👋")))
            #expect($0.changeCount != changeCount)
            #expect($0.readText() == "héllo\n👋")
            #expect($0.readFileURLs().isEmpty)
            #expect($0.availableTypes.contains(.writtenByFastFire))
        }
    }

    @Test func writesFiles() {
        withPasteboard {
            let urls = [URL(filePath: "/tmp/a b.txt"), URL(filePath: "/tmp/ü.txt")]
            #expect($0.write(.files(urls)))
            #expect($0.availableTypes.contains(.fileURL))
            #expect($0.availableTypes.contains(.writtenByFastFire))
            #expect($0.readFileURLs().map(\.path) == urls.map(\.path))
        }
    }

    @Test func writingReplacesPreviousContent() {
        withPasteboard {
            #expect($0.write(.files([URL(filePath: "/tmp/a")])))
            #expect($0.write(.text("a")))
            #expect($0.readFileURLs().isEmpty)
        }
    }

    @Test func resolvesFileReferenceURLs() throws {
        let directory = try TemporaryDirectory()
        let url = directory.url.appending(path: "a.txt")
        try Data().write(to: url)
        let reference = try #require((url as NSURL).fileReferenceURL())
        try withPasteboard {
            $0.clearContents()
            #expect($0.writeObjects([reference as NSURL]))
            let read = try #require($0.readFileURLs().first)
            #expect(read.lastPathComponent == "a.txt")
        }
    }

    @Test func ignoresWebURLs() throws {
        let url = try #require(NSURL(string: "https://example.com"))
        withPasteboard {
            $0.clearContents()
            #expect($0.writeObjects([url]))
            #expect($0.readFileURLs().isEmpty)
        }
    }

    @Test func availableTypesCoverAllItems() {
        withPasteboard {
            let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
            let first = NSPasteboardItem()
            first.setString("a", forType: .string)
            let second = NSPasteboardItem()
            second.setString("b", forType: concealed)
            $0.clearContents()
            #expect($0.writeObjects([first, second]))
            #expect($0.availableTypes.contains(concealed))
        }
    }

    @Test func monitorRecordsFromRealPasteboard() {
        withPasteboard {
            let store = ClipboardStore(fileURL: nil)
            let monitor = ClipboardMonitor(store: store, pasteboard: $0, sourceApp: { nil })
            $0.clearContents()
            $0.setString("a", forType: .string)
            monitor.poll()
            #expect(store.items.map(\.content) == [.text("a")])
        }
    }

    @Test func monitorDoesNotRecordWhatTheWriterRecorded() throws {
        try withPasteboard {
            let store = ClipboardStore(fileURL: nil)
            store.add(.files([URL(filePath: "/tmp/a")]), sourceApp: "Finder", at: .reference)
            let monitor = ClipboardMonitor(store: store, pasteboard: $0, sourceApp: { "Wrong" })
            let writer = ClipboardWriter(store: store, pasteboard: $0)
            let id = try #require(store.items.first).id
            #expect(writer.copy(itemID: id))
            monitor.poll()
            #expect(store.items.map(\.sourceApp) == ["Finder"])
        }
    }
}
