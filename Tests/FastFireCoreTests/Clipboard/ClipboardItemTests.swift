import Foundation
import Testing
@testable import FastFireCore

struct ClipboardItemTests {
    private static let maxBytes = ClipboardItem.Content.maxTextBytes

    @Test(arguments: [
        .text("hello\n\"wörld\" 👋"),
        .files([URL(filePath: "/tmp/a b.txt"), URL(filePath: "/tmp/ü.txt")]),
    ] as [ClipboardItem.Content])
    func survivesCoding(content: ClipboardItem.Content) throws {
        let item = ClipboardItem(content: content, copiedAt: .reference, sourceApp: "Safari")
        let data = try JSONEncoder().encode(item)
        #expect(try JSONDecoder().decode(ClipboardItem.self, from: data) == item)
    }

    @Test(arguments: [
        (.text("a"), true),
        (.text("  a\n"), true),
        (.text(""), false),
        (.text(" \n\t\u{00A0}"), false),
        (.text(String(repeating: "a", count: maxBytes)), true),
        (.text(String(repeating: "a", count: maxBytes + 1)), false),
        (.text(String(repeating: "é", count: maxBytes / 2 + 1)), false),
        (.files([URL(filePath: "/tmp/a")]), true),
        (.files([]), false),
    ] as [(ClipboardItem.Content, Bool)])
    func isRecordable(content: ClipboardItem.Content, expected: Bool) {
        #expect(content.isRecordable == expected)
    }
}
