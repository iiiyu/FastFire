import Carbon.HIToolbox
import Testing
@testable import FastFireCore

@MainActor
struct HotKeyControllerTests {
    private let suite: TemporaryDefaults
    private let registrar = FakeRegistrar()
    private let controller: HotKeyController
    private let other = HotKey.samples[1]

    init() throws {
        suite = try TemporaryDefaults()
        controller = HotKeyController(
            center: HotKeyCenter(registrar: registrar),
            preference: HotKeyPreference(defaults: suite.defaults)
        )
    }

    @Test func startRegistersTheStoredHotKey() {
        var presses = 0
        controller.onPress = { presses += 1 }
        controller.start()
        #expect(controller.error == nil)
        #expect(registrar.press(.default))
        #expect(presses == 1)
    }

    @Test func startReportsAFailure() {
        registrar.rejected = [.default]
        controller.start()
        #expect(controller.error != nil)
    }

    @Test func changeIsStored() {
        controller.start()
        controller.change(to: other)
        #expect(controller.error == nil)
        #expect(registrar.live == [other])
        #expect(HotKeyPreference(defaults: suite.defaults).hotKey == other)
    }

    /// While recording, the earlier hotkey is suspended, so it has to be registered again.
    @Test func failedChangeRestoresTheSuspendedHotKey() {
        controller.start()
        controller.suspend()
        #expect(registrar.live.isEmpty)
        registrar.rejected = [other]
        controller.change(to: other)
        #expect(controller.error as? HotKeyError == .registrationFailed(other, status: -9878))
        #expect(controller.hotKey == .default)
        #expect(registrar.live == [.default])
    }

    @Test func successClearsTheError() {
        registrar.rejected = [other]
        controller.change(to: other)
        controller.change(to: .default)
        #expect(controller.error == nil)
    }
}

@Test(arguments: [
    (kVK_Space, .option, .recorded(.default)),
    (kVK_Escape, .command, .recorded(HotKey(keyCode: UInt32(kVK_Escape), modifiers: .command))),
    (kVK_Escape, HotKey.Modifiers(), .cancelled),
    (kVK_Tab, .shift, .cancelled),
    (kVK_ANSI_K, HotKey.Modifiers(), .needsModifier),
    (kVK_ANSI_K, .shift, .needsModifier),
] as [(Int, HotKey.Modifiers, HotKeyRecording)])
func interpretsRecordedKeys(keyCode: Int, modifiers: HotKey.Modifiers, expected: HotKeyRecording) {
    #expect(HotKeyRecording(keyCode: UInt32(keyCode), modifiers: modifiers) == expected)
}
