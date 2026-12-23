import Foundation
import Testing
@testable import FastFireCore

struct ClipboardPreviewTests {
    @Test(arguments: [
        ("hello", "hello"),
        ("  hello \n\n\t world\r\n", "hello world"),
        ("a\u{00A0}b", "a b"),
        ("", ""),
        (" \n", ""),
        (String(repeating: "a", count: 200), String(repeating: "a", count: 200)),
        (String(repeating: "a", count: 5000), String(repeating: "a", count: 200) + "…"),
        (String(repeating: " ", count: 5000) + "a", "a"),
    ])
    func singleLine(text: String, expected: String) {
        #expect(ClipboardPreview.singleLine(text) == expected)
    }

    @Test(arguments: [("abc", 3, "abc"), ("abcd", 3, "abc…"), ("", 3, ""), ("👨‍👩‍👧é!", 2, "👨‍👩‍👧é…")])
    func truncate(text: String, maxLength: Int, expected: String) {
        #expect(ClipboardPreview.truncate(text, to: maxLength) == expected)
    }

    @Test(arguments: [
        ("https://example.com", true),
        (" HTTP://example.com/a?b=c#d\n", true),
        ("example.com", false),
        ("https://", false),
        ("https://example.com and more", false),
        ("https://example.com\nhttps://example.org", false),
        ("ftp://example.com", false),
        ("javascript:alert(1)", false),
        ("hello", false),
        ("", false),
        ("https://example.com/" + String(repeating: "a", count: 3000), false),
    ])
    func isLink(text: String, expected: Bool) {
        #expect(ClipboardPreview.isLink(text) == expected)
    }

    @Test(arguments: [
        ([], "No files"),
        (["/tmp/a b.txt"], "a b.txt"),
        (["/tmp/a", "/tmp/b"], "a and 1 more"),
        (["/tmp/a", "/tmp/b", "/tmp/c"], "a and 2 more"),
    ])
    func fileTitle(paths: [String], expected: String) {
        #expect(ClipboardPreview.fileTitle(paths.map { URL(filePath: $0) }) == expected)
    }

    @Test(arguments: [("", []), (" \n ", []), ("Foo", ["foo"]), ("  Éa  b\t", ["ea", "b"])])
    func searchTerms(query: String, expected: [String]) {
        #expect(ClipboardPreview.searchTerms(in: query) == expected)
    }

    @Test(arguments: [
        ("", true), ("CAFE", true), ("café", true), ("creme cafe", true),
        ("brûlée", true), ("cafe tea", false), ("caf\u{65}\u{301}", true),
    ])
    func matches(query: String, expected: Bool) {
        let preview = ClipboardPreview(.text("Café\nCrème Brulee"))
        #expect(preview.matches(ClipboardPreview.searchTerms(in: query)) == expected)
    }

    @Test func textPreview() {
        let preview = ClipboardPreview(.text(" a\nb "))
        #expect(preview.title == "a b")
        #expect(preview.detail == " a\nb ")
        #expect(preview.icon == .symbol("doc.text"))
    }

    @Test func linkIcon() {
        #expect(ClipboardPreview(.text("https://example.com")).icon == .symbol("link"))
    }

    @Test func filePreview() {
        let urls = [URL(filePath: "/tmp/a b.txt"), URL(filePath: "/tmp/ü")]
        let preview = ClipboardPreview(.files(urls))
        #expect(preview.detail == "/tmp/a b.txt\n/tmp/ü")
        #expect(preview.icon == .file(urls[0]))
    }

    @Test func detailIsBounded() {
        let preview = ClipboardPreview(.text(String(repeating: "a", count: 100_000)))
        #expect(preview.detail.count == ClipboardPreview.maxDetailLength + 1)
    }
}
