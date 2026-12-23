import Foundation
import Testing
@testable import FastFireCore

@MainActor
struct ClipboardStoreTests {
    private let directory: TemporaryDirectory
    private let fileURL: URL

    init() throws {
        directory = try TemporaryDirectory()
        fileURL = directory.url.appending(path: "history.json")
    }

    /// By default changes are only saved when the store doesn't wait to batch them.
    private func makeStore(limit: Int = 200, saveDelay: Duration = .seconds(3600)) -> ClipboardStore {
        ClipboardStore(fileURL: fileURL, limit: limit, saveDelay: saveDelay)
    }

    private func texts(_ items: [ClipboardItem]) -> [String] {
        items.compactMap { if case .text(let text) = $0.content { text } else { nil } }
    }

    private func textsOnDisk() throws -> [String] {
        texts(try ClipboardHistoryFile(url: fileURL).read())
    }

    private var fileExists: Bool {
        FileManager.default.fileExists(atPath: fileURL.path)
    }

    // MARK: In memory

    @Test func newestItemIsFirst() {
        let store = ClipboardStore(fileURL: nil)
        store.add(.text("a"), sourceApp: "Safari", at: .reference)
        store.add(.text("b"), sourceApp: nil, at: .reference + 1)
        #expect(texts(store.items) == ["b", "a"])
        #expect(store.items.last?.sourceApp == "Safari")
        #expect(store.items.last?.copiedAt == .reference)
    }

    @Test(arguments: [.text("a"), .files([URL(filePath: "/tmp/a")])] as [ClipboardItem.Content])
    func copyingAgainMovesToTopAndKeepsID(content: ClipboardItem.Content) {
        let store = ClipboardStore(fileURL: nil)
        store.add(content, sourceApp: "Safari", at: .reference)
        let id = store.items.first?.id
        store.add(.text("other"), sourceApp: nil, at: .reference + 1)
        store.add(content, sourceApp: "Mail", at: .reference + 2)
        #expect(store.items.count == 2)
        #expect(store.items.first?.id == id)
        #expect(store.items.first?.copiedAt == .reference + 2)
        #expect(store.items.first?.sourceApp == "Mail")
    }

    @Test(arguments: [(2, ["c", "b"]), (3, ["c", "b", "a"]), (0, []), (-1, [])])
    func dropsOldestItemsOverLimit(limit: Int, expected: [String]) {
        let store = ClipboardStore(fileURL: nil, limit: limit)
        for text in ["a", "b", "c"] { store.add(.text(text), sourceApp: nil, at: .reference) }
        #expect(texts(store.items) == expected)
    }

    @Test func findsItemByID() throws {
        let store = ClipboardStore(fileURL: nil)
        store.add(.text("a"), sourceApp: nil, at: .reference)
        let item = try #require(store.items.first)
        #expect(store.item(id: item.id) == item)
        #expect(store.item(id: UUID()) == nil)
    }

    @Test func deletesOnlyTheGivenItem() throws {
        let store = ClipboardStore(fileURL: nil)
        store.add(.text("a"), sourceApp: nil, at: .reference)
        store.add(.text("b"), sourceApp: nil, at: .reference)
        store.delete(id: UUID())
        #expect(store.items.count == 2)
        store.delete(id: try #require(store.items.first).id)
        #expect(texts(store.items) == ["a"])
    }

    @Test func memoryOnlyStoreSupportsClearAndFlush() {
        let store = ClipboardStore(fileURL: nil)
        store.add(.text("a"), sourceApp: nil, at: .reference)
        store.flush()
        store.clear()
        #expect(store.items.isEmpty)
    }

    @Test func defaultFileIsInApplicationSupport() {
        #expect(ClipboardStore.defaultFileURL.path.hasSuffix(
            "/Library/Application Support/FastFire/clipboard-history.json"
        ))
    }

    // MARK: On disk

    @Test func flushPersistsPendingChanges() {
        let store = makeStore()
        store.add(.text("a"), sourceApp: "Safari", at: .reference)
        store.add(.files([URL(filePath: "/tmp/a")]), sourceApp: nil, at: .reference)
        store.flush()
        #expect(makeStore().items == store.items)
    }

    @Test func addingIsNotSavedImmediately() {
        let store = makeStore()
        store.add(.text("a"), sourceApp: nil, at: .reference)
        store.waitForDisk()
        #expect(!fileExists)
    }

    @Test func addingIsSavedAfterDelay() async {
        let store = makeStore(saveDelay: .milliseconds(1))
        store.add(.text("a"), sourceApp: nil, at: .reference)
        #expect(await eventually { fileExists })
        store.add(.text("b"), sourceApp: nil, at: .reference)
        #expect(await eventually { (try? textsOnDisk()) == ["b", "a"] })
    }

    @Test func deletingRemovesFromDiskWithoutDelay() throws {
        let store = makeStore()
        store.add(.text("secret"), sourceApp: nil, at: .reference)
        store.add(.text("b"), sourceApp: nil, at: .reference)
        store.flush()
        store.delete(id: try #require(store.items.last).id)
        store.waitForDisk()
        #expect(try textsOnDisk() == ["b"])
    }

    @Test func clearingRemovesFromDiskWithoutDelay() throws {
        let store = makeStore()
        store.add(.text("secret"), sourceApp: nil, at: .reference)
        store.flush()
        store.add(.text("pending"), sourceApp: nil, at: .reference)
        store.clear()
        store.waitForDisk()
        #expect(try directory.contents().isEmpty)
        store.flush()
        #expect(try directory.contents().isEmpty)
    }

    @Test func writesHappenInOrder() throws {
        let store = makeStore()
        for number in 0..<50 {
            store.add(.text("\(number)"), sourceApp: nil, at: .reference)
            store.add(.text("temporary"), sourceApp: nil, at: .reference)
            store.delete(id: try #require(store.items.first).id)
        }
        store.waitForDisk()
        #expect(try textsOnDisk() == (0..<50).reversed().map(String.init))
    }

    @Test func appliesLimitWhenLoading() {
        let store = makeStore()
        for text in ["a", "b", "c"] { store.add(.text(text), sourceApp: nil, at: .reference) }
        store.flush()
        #expect(texts(makeStore(limit: 2).items) == ["c", "b"])
    }

    @Test(arguments: ["", "not json", #"[{"id": 1}]"#, "{}"])
    func corruptFileIsMovedAside(contents: String) throws {
        try Data(contents.utf8).write(to: fileURL)
        let store = makeStore()
        #expect(store.items.isEmpty)
        let name = try #require(try directory.contents().first)
        #expect(name.hasPrefix("history.json.corrupt-"))
        #expect(try String(contentsOf: directory.url.appending(path: name), encoding: .utf8) == contents)

        store.add(.text("a"), sourceApp: nil, at: .reference)
        store.flush()
        #expect(try textsOnDisk() == ["a"])
        #expect(try directory.contents().count == 2)
    }

    @Test func clearingAlsoRemovesCorruptFiles() throws {
        try Data("secret".utf8).write(to: fileURL)
        let store = makeStore()
        store.clear()
        store.waitForDisk()
        #expect(try directory.contents().isEmpty)
    }

    @Test func unmovableCorruptFileIsNotOverwritten() throws {
        try Data("corrupt".utf8).write(to: fileURL)
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: directory.url.path)
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o700], ofItemAtPath: directory.url.path
            )
        }
        let store = makeStore()
        store.add(.text("a"), sourceApp: nil, at: .reference)
        store.flush()
        #expect(texts(store.items) == ["a"])
        #expect(try String(contentsOf: fileURL, encoding: .utf8) == "corrupt")
    }
}
