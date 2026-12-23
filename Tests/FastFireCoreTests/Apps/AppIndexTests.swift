import Foundation
import Testing
@testable import FastFireCore

@MainActor
struct AppIndexTests {
    @Test func refreshPublishesApps() async {
        let index = AppIndex(folders: []) { [.stub("Safari")] }
        var changes = 0
        index.onChange = { changes += 1 }

        await index.refresh()
        #expect(index.apps.map(\.name) == ["Safari"])
        #expect(changes == 1)

        await index.refresh()
        #expect(changes == 1, "Nothing changed the second time")
    }

    @Test func staleScanDoesNotReplaceNewerResult() async {
        let scans = ControlledScans()
        let index = AppIndex(folders: []) { await scans.next() }

        let older = Task { await index.refresh() }
        await scans.waitForScan(1)
        let newer = Task { await index.refresh() }
        await scans.waitForScan(2)

        await scans.finish(2, with: [.stub("New")])
        await newer.value
        await scans.finish(1, with: [.stub("Old")])
        await older.value
        #expect(index.apps.map(\.name) == ["New"])
    }

    @Test func olderScanIsUsedUntilNewerFinishes() async {
        let scans = ControlledScans()
        let index = AppIndex(folders: []) { await scans.next() }

        let older = Task { await index.refresh() }
        await scans.waitForScan(1)
        let newer = Task { await index.refresh() }
        await scans.waitForScan(2)

        await scans.finish(1, with: [.stub("Old")])
        await older.value
        #expect(index.apps.map(\.name) == ["Old"])
        await scans.finish(2, with: [.stub("New")])
        await newer.value
        #expect(index.apps.map(\.name) == ["New"])
    }

    @Test(.timeLimit(.minutes(1)))
    func noticesInstalledAndRemovedApps() async throws {
        let folder = try TemporaryFolder()
        try folder.makeApp("First.app")
        let index = AppIndex(scanner: AppScanner(roots: [folder.url]))
        let (changes, continuation) = AsyncStream.makeStream(of: [String].self)
        index.onChange = { [unowned index] in continuation.yield(index.apps.map(\.name)) }
        index.start()
        defer { index.stop() }

        var iterator = changes.makeAsyncIterator()
        #expect(await iterator.next() == ["First"])
        let second = try folder.makeApp("Second.app")
        #expect(await iterator.next() == ["First", "Second"])
        try FileManager.default.removeItem(at: second)
        #expect(await iterator.next() == ["First"])
    }

    @Test func stoppedIndexIgnoresRunningScan() async {
        let scans = ControlledScans()
        let index = AppIndex(folders: []) { await scans.next() }
        index.start()
        await scans.waitForScan(1)
        index.stop()
        await scans.finish(1, with: [.stub("Late")])

        index.start()
        await scans.waitForScan(2)
        #expect(index.apps == [])
        await scans.finish(2, with: [])
        index.stop()
    }
}

/// Scans that finish when, and in the order in which, the test says so.
private actor ControlledScans {
    private var running: [Int: CheckedContinuation<[AppRecord], Never>] = [:]
    private var waiting: [Int: CheckedContinuation<Void, Never>] = [:]
    private var count = 0

    func next() async -> [AppRecord] {
        count += 1
        let number = count
        return await withCheckedContinuation { continuation in
            running[number] = continuation
            waiting.removeValue(forKey: number)?.resume()
        }
    }

    func waitForScan(_ number: Int) async {
        guard count < number else { return }
        await withCheckedContinuation { waiting[number] = $0 }
    }

    func finish(_ number: Int, with apps: [AppRecord]) {
        running.removeValue(forKey: number)?.resume(returning: apps)
    }
}
