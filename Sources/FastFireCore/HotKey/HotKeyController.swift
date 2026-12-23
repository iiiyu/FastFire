import Foundation

/// The user's hotkey: keeps the stored choice and what is registered in step.
@MainActor
public final class HotKeyController {
    public var onPress: (() -> Void)?
    /// Why the last attempt to register a hotkey failed; nil if it succeeded.
    public private(set) var error: (any Error)?

    private let center: HotKeyCenter
    private let preference: HotKeyPreference

    public init(center: HotKeyCenter = HotKeyCenter(), preference: HotKeyPreference = HotKeyPreference()) {
        self.center = center
        self.preference = preference
    }

    public var hotKey: HotKey { preference.hotKey }

    /// Registers the stored hotkey.
    public func start() {
        error = register(hotKey)
    }

    /// Lets the hotkey through, so that it can be typed while recording a new one.
    public func suspend() {
        center.unregister()
    }

    /// Stores the hotkey if it can be registered. Otherwise the earlier one stays in use.
    public func change(to newHotKey: HotKey) {
        let failure = register(newHotKey)
        if failure == nil {
            preference.hotKey = newHotKey
        } else {
            start()
        }
        error = failure
    }

    private func register(_ hotKey: HotKey) -> (any Error)? {
        do {
            try center.register(hotKey) { [weak self] in self?.onPress?() }
            return nil
        } catch {
            return error
        }
    }
}
