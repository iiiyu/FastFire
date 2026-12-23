import AppKit
import Foundation
@testable import FastFireCore

@MainActor
final class FakePasteboard: PasteboardReading, PasteboardWriting {
    var changeCount = 0
    var availableTypes: [NSPasteboard.PasteboardType] = []
    var text: String?
    var fileURLs: [URL] = []
    var acceptsWrites = true
    var onRead: () -> Void = {}
    private(set) var readCount = 0
    private(set) var written: [ClipboardItem.Content] = []

    func readText() -> String? {
        didRead()
        return text
    }

    func readFileURLs() -> [URL] {
        didRead()
        return fileURLs
    }

    func write(_ content: ClipboardItem.Content) -> Bool {
        guard acceptsWrites else { return false }
        written.append(content)
        return true
    }

    /// Simulates another app copying something.
    func simulateCopy(
        text: String? = nil,
        files: [URL] = [],
        extraTypes: [NSPasteboard.PasteboardType] = []
    ) {
        changeCount += 1
        self.text = text
        fileURLs = files
        availableTypes = (text == nil ? [] : [.string]) + (files.isEmpty ? [] : [.fileURL]) + extraTypes
    }

    private func didRead() {
        readCount += 1
        onRead()
    }
}

/// A directory that is removed when the instance is released.
final class TemporaryDirectory {
    let url = FileManager.default.temporaryDirectory.appending(path: "FastFireTests-\(UUID().uuidString)")

    init() throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func contents() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: url.path)
    }
}

/// Waits for something asynchronous; the generous timeout only matters for failing tests.
@MainActor
func eventually(_ condition: () -> Bool) async -> Bool {
    let deadline = ContinuousClock.now + .seconds(20)
    while ContinuousClock.now < deadline {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return condition()
}

extension Date {
    static let reference = Date(timeIntervalSinceReferenceDate: 800_000_000)
}
