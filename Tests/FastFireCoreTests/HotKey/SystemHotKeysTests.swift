import Carbon.HIToolbox
import Testing
@testable import FastFireCore

struct SystemHotKeysTests {
    private func entry(enabled: Bool = true, keyCode: Int = kVK_Space, modifiers: Int = cmdKey) -> [String: Any] {
        [
            kHISymbolicHotKeyEnabled: enabled,
            kHISymbolicHotKeyCode: keyCode,
            kHISymbolicHotKeyModifiers: modifiers,
        ]
    }

    @Test func readsEnabledShortcuts() {
        let expected = HotKey(keyCode: UInt32(kVK_Space), modifiers: [.command, .shift])
        #expect(SystemHotKeys.enabled(in: [entry(modifiers: cmdKey | shiftKey)]) == [expected])
    }

    @Test func skipsDisabledAndMalformedShortcuts() {
        let entries = [entry(enabled: false), entry(keyCode: -1), [:], [kHISymbolicHotKeyEnabled: true]]
        #expect(SystemHotKeys.enabled(in: entries).isEmpty)
    }
}

@MainActor
struct SystemHotKeyConflictTests {
    @Test func registrarRefusesSystemShortcuts() {
        let registrar = CarbonHotKeyRegistrar(systemHotKeys: { [.default] })
        #expect(throws: HotKeyError.usedBySystem(.default)) {
            _ = try registrar.register(.default, id: 1)
        }
    }
}
