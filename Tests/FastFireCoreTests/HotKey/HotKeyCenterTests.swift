import Carbon.HIToolbox
import Testing
@testable import FastFireCore

@MainActor
private final class FakeRegistrar: HotKeyRegistering {
    private final class Registration {}
    private final class WeakBox {
        weak var registration: Registration?
        init(_ registration: Registration) { self.registration = registration }
    }

    var onPress: ((UInt32) -> Bool)?
    var rejected: Set<HotKey> = []
    private var registrations: [(id: UInt32, hotKey: HotKey, box: WeakBox)] = []

    var live: [HotKey] {
        registrations.filter { $0.box.registration != nil }.map(\.hotKey)
    }

    func register(_ hotKey: HotKey, id: UInt32) throws -> AnyObject {
        guard !rejected.contains(hotKey), !live.contains(hotKey) else {
            throw HotKeyError.registrationFailed(hotKey, status: -9878)
        }
        let registration = Registration()
        registrations.append((id, hotKey, WeakBox(registration)))
        return registration
    }

    /// Presses a hotkey, even one unregistered since, as if its event had still been queued.
    @discardableResult
    func press(_ hotKey: HotKey) -> Bool {
        guard let id = registrations.last(where: { $0.hotKey == hotKey })?.id else { return false }
        return onPress?(id) ?? false
    }
}

@MainActor
struct HotKeyCenterTests {
    private let registrar = FakeRegistrar()
    private let first = HotKey.presets[0]
    private let second = HotKey.presets[1]

    @Test func pressCallsHandler() throws {
        let center = HotKeyCenter(registrar: registrar)
        var presses = 0
        try center.register(first) { presses += 1 }
        #expect(registrar.press(first))
        #expect(registrar.press(first))
        #expect(presses == 2)
    }

    @Test func registeringReplacesTheEarlierHotKey() throws {
        let center = HotKeyCenter(registrar: registrar)
        var log: [String] = []
        try center.register(first) { log.append("first") }
        try center.register(second) { log.append("second") }
        #expect(registrar.live == [second])
        #expect(!registrar.press(first))
        #expect(registrar.press(second))
        #expect(log == ["second"])
    }

    @Test func registeringTheSameHotKeyReplacesTheHandler() throws {
        let center = HotKeyCenter(registrar: registrar)
        var log: [String] = []
        try center.register(first) { log.append("old") }
        try center.register(first) { log.append("new") }
        registrar.press(first)
        #expect(registrar.live == [first])
        #expect(log == ["new"])
    }

    @Test func failedRegistrationKeepsTheOldHotKey() throws {
        let center = HotKeyCenter(registrar: registrar)
        registrar.rejected = [second]
        var presses = 0
        try center.register(first) { presses += 1 }
        #expect(throws: HotKeyError.registrationFailed(second, status: -9878)) {
            try center.register(second) { Issue.record("Rejected hotkey was called") }
        }
        #expect(registrar.live == [first])
        #expect(registrar.press(first))
        #expect(presses == 1)
    }

    @Test func unregisterStopsThePresses() throws {
        let center = HotKeyCenter(registrar: registrar)
        try center.register(first) { Issue.record("Unregistered hotkey was called") }
        center.unregister()
        center.unregister()
        #expect(registrar.live.isEmpty)
        #expect(!registrar.press(first))
    }

    @Test func handlerMayUnregister() throws {
        let center = HotKeyCenter(registrar: registrar)
        try center.register(first) { center.unregister() }
        #expect(registrar.press(first))
        #expect(registrar.live.isEmpty)
    }

    @Test func releasingTheCenterUnregisters() throws {
        var center: HotKeyCenter? = HotKeyCenter(registrar: registrar)
        try center?.register(first) { Issue.record("Released center was called") }
        center = nil
        #expect(registrar.live.isEmpty)
        #expect(!registrar.press(first))
    }

    @Test func errorsNameTheHotKey() {
        let error = HotKeyError.registrationFailed(first, status: -9878)
        #expect(error.localizedDescription == "The hotkey ⌥Space could not be registered (error -9878).")
        #expect(HotKeyError.handlerInstallationFailed(status: 1).localizedDescription
            == "Hotkeys are unavailable (error 1).")
    }
}

/// Sends made-up Carbon events, so that no real hotkey is taken from the user.
@MainActor
@Suite(.serialized)
struct CarbonHotKeyRegistrarTests {
    @Test func deliversEventsUntilReleased() throws {
        var registrar: CarbonHotKeyRegistrar? = CarbonHotKeyRegistrar()
        var ids: [UInt32] = []
        registrar?.onPress = { ids.append($0); return true }
        try registrar?.installEventHandlerIfNeeded()
        try registrar?.installEventHandlerIfNeeded()

        #expect(try sendPress(id: 7) == noErr)
        #expect(ids == [7])

        registrar = nil
        #expect(try sendPress(id: 8) != noErr)
        #expect(ids == [7])
    }

    @Test func ignoresHotKeysOfOthers() throws {
        let registrar = CarbonHotKeyRegistrar()
        registrar.onPress = { _ in Issue.record("Foreign hotkey was called"); return true }
        try registrar.installEventHandlerIfNeeded()
        #expect(try sendPress(id: 1, signature: 0) != noErr)
    }

    @Test func survivesReleaseByItsOwnHandler() throws {
        var registrar: CarbonHotKeyRegistrar? = CarbonHotKeyRegistrar()
        registrar?.onPress = { _ in registrar = nil; return true }
        try registrar?.installEventHandlerIfNeeded()
        #expect(try sendPress(id: 1) == noErr)
        #expect(registrar == nil)
    }

    private func sendPress(
        id: UInt32, signature: OSType = CarbonHotKeyRegistrar.signature
    ) throws -> OSStatus {
        var event: EventRef?
        CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &event)
        let created = try #require(event)
        defer { ReleaseEvent(created) }
        var hotKeyID = EventHotKeyID(signature: signature, id: id)
        SetEventParameter(
            created, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
            MemoryLayout<EventHotKeyID>.size, &hotKeyID
        )
        return SendEventToEventTarget(created, GetApplicationEventTarget())
    }
}
