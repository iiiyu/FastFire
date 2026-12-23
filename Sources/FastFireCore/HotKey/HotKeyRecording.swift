import Carbon.HIToolbox

/// What a key press means while the user records a hotkey.
public enum HotKeyRecording: Equatable, Sendable {
    case recorded(HotKey)
    case cancelled
    /// Without ⌘, ⌥ or ⌃, the hotkey would swallow ordinary typing.
    case needsModifier

    public init(keyCode: UInt32, modifiers: HotKey.Modifiers) {
        let hotKey = HotKey(keyCode: keyCode, modifiers: modifiers)
        if hotKey.isUsable {
            self = .recorded(hotKey)
        } else if [kVK_Escape, kVK_Tab].contains(Int(keyCode)) {
            self = .cancelled
        } else {
            self = .needsModifier
        }
    }
}
