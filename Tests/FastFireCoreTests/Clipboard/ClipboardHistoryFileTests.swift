import Foundation
import Testing
@testable import FastFireCore

struct ClipboardHistoryFileTests {
    private let directory: TemporaryDirectory
    private let file: ClipboardHistoryFile
    private let items = [ClipboardItem(content: .text("a"), copiedAt: .reference)]

    init() throws {
        directory = try TemporaryDirectory()
        file = ClipboardHistoryFile(url: directory.url.appending(path: "nested/history.json"))
    }

    private func permissions(of url: URL) throws -> Int? {
        try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int
    }

    @Test func missingFileIsEmpty() throws {
        #expect(try file.read().isEmpty)
    }

    @Test func readsWhatWasWritten() throws {
        try file.write(items)
        #expect(try file.read() == items)
    }

    @Test func isPrivateToTheUser() throws {
        try file.write(items)
        #expect(try permissions(of: file.url) == 0o600)
        #expect(try permissions(of: file.url.deletingLastPathComponent()) == 0o700)
    }

    @Test func tightensExistingPermissions() throws {
        let nested = file.url.deletingLastPathComponent()
        try file.write(items)
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.url.path)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: nested.path)
        try file.write(items)
        #expect(try permissions(of: file.url) == 0o600)
        #expect(try permissions(of: nested) == 0o700)
    }

    @Test func movesAsideWithoutOverwritingEarlierFiles() throws {
        try file.write(items)
        let first = try file.moveAside()
        try file.write([])
        let second = try file.moveAside()
        #expect(first != second)
        #expect(try ClipboardHistoryFile(url: first).read() == items)
        #expect(try file.read().isEmpty)
    }

    @Test func removeAllOnlyRemovesHistoryFiles() throws {
        let nested = file.url.deletingLastPathComponent()
        try file.write(items)
        try file.moveAside()
        try file.write(items)
        try Data().write(to: nested.appending(path: "settings.json"))
        try file.removeAll()
        #expect(try FileManager.default.contentsOfDirectory(atPath: nested.path) == ["settings.json"])
    }

    @Test func removeAllToleratesMissingDirectory() throws {
        try file.removeAll()
    }
}
