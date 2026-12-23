import Foundation
import Testing
@testable import FastFireCore

@MainActor
struct ClipboardRecorderTests {
    private let suite: TemporaryDefaults
    private let pasteboard = FakePasteboard()
    private let monitor: ClipboardMonitor
    private let recorder: ClipboardRecorder

    init() throws {
        suite = try TemporaryDefaults()
        let store = ClipboardStore(fileURL: nil)
        // Tests poll by hand.
        monitor = ClipboardMonitor(store: store, pasteboard: pasteboard, interval: 3600)
        recorder = ClipboardRecorder(store: store, monitor: monitor, defaults: suite.defaults)
    }

    @Test func recordsByDefault() {
        #expect(recorder.isRecording)
        #expect(recorder.limit == 200)
        recorder.start()
        #expect(monitor.isRunning)
        recorder.stop()
        #expect(!monitor.isRunning)
    }

    @Test func pausingIsRemembered() {
        recorder.start()
        recorder.isRecording = false
        #expect(!monitor.isRunning)
        recorder.start()
        #expect(!monitor.isRunning)
        recorder.isRecording = true
        #expect(monitor.isRunning)
        recorder.stop()
    }

    @Test func doesNotRecordWhatWasCopiedWhilePaused() {
        recorder.isRecording = false
        pasteboard.simulateCopy(text: "secret")
        recorder.isRecording = true
        monitor.poll()
        #expect(recorder.store.items.isEmpty)
        recorder.stop()
    }

    @Test func loweringTheLimitTrims() {
        for index in 0..<60 { recorder.store.add(.text("\(index)"), sourceApp: nil, at: .reference) }
        recorder.limit = 50
        #expect(recorder.store.items.count == 50)
        #expect(recorder.store.items.first?.content == .text("59"))
        #expect(ClipboardRecorder.storedLimit(in: suite.defaults) == 50)
    }

    @Test(arguments: [0, -5, 7, 1_000_000])
    func unknownLimitsFallBack(stored: Int) {
        suite.defaults.set(stored, forKey: ClipboardRecorder.limitKey)
        #expect(ClipboardRecorder.storedLimit(in: suite.defaults) == ClipboardRecorder.defaultLimit)
    }
}
