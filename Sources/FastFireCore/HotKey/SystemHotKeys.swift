import Carbon.HIToolbox

/// The shortcuts that macOS itself uses. `RegisterEventHotKey` accepts them without an error,
/// but the system then takes the key press.
enum SystemHotKeys {
    static func enabled() -> Set<HotKey> {
        var array: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&array) == noErr,
              let entries = array?.takeRetainedValue() as? [[String: Any]] else { return [] }
        return enabled(in: entries)
    }

    static func enabled(in entries: [[String: Any]]) -> Set<HotKey> {
        Set(entries.compactMap(hotKey))
    }

    private static func hotKey(from entry: [String: Any]) -> HotKey? {
        guard entry[kHISymbolicHotKeyEnabled] as? Bool == true,
              let keyCode = entry[kHISymbolicHotKeyCode] as? Int,
              let flags = entry[kHISymbolicHotKeyModifiers] as? Int,
              let keyCode = UInt32(exactly: keyCode),
              let flags = UInt32(exactly: flags) else { return nil }
        return HotKey(keyCode: keyCode, modifiers: .init(carbonFlags: flags))
    }
}
