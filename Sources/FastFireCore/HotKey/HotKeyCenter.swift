import Foundation

public enum HotKeyError: Error, Equatable, LocalizedError {
    /// Carbon refused the hotkey; `status` is its `OSStatus`.
    case registrationFailed(HotKey, status: Int32)
    /// The shortcut is turned on in System Settings.
    case usedBySystem(HotKey)
    case handlerInstallationFailed(status: Int32)

    public var errorDescription: String? {
        switch self {
        case .registrationFailed(let hotKey, let status):
            "The hotkey \(hotKey.displayString) could not be registered (error \(status))."
        case .usedBySystem(let hotKey):
            "macOS already uses \(hotKey.displayString)."
        case .handlerInstallationFailed(let status):
            "Hotkeys are unavailable (error \(status))."
        }
    }
}

/// Keeps at most one global hotkey registered. Release it on the main thread.
@MainActor
public final class HotKeyCenter {
    private struct Active {
        let id: UInt32
        let hotKey: HotKey
        /// Releasing this unregisters the hotkey.
        let registration: AnyObject
        let handler: @MainActor () -> Void
    }

    private let registrar: any HotKeyRegistering
    private var active: Active?
    private var lastID: UInt32 = 0

    public convenience init() {
        self.init(registrar: CarbonHotKeyRegistrar())
    }

    init(registrar: any HotKeyRegistering) {
        self.registrar = registrar
        registrar.onPress = { [weak self] id in self?.handlePress(id: id) ?? false }
    }

    /// Replaces the current hotkey. If this throws, the current one keeps working.
    public func register(_ hotKey: HotKey, handler: @escaping @MainActor () -> Void) throws {
        // Carbon refuses to register the same combination twice, so keep the registration.
        if let active, active.hotKey == hotKey {
            self.active = Active(
                id: active.id, hotKey: hotKey, registration: active.registration, handler: handler
            )
            return
        }
        lastID &+= 1
        let registration = try registrar.register(hotKey, id: lastID)
        active = Active(id: lastID, hotKey: hotKey, registration: registration, handler: handler)
    }

    public func unregister() {
        active = nil
    }

    /// Returns whether the press belonged to the current hotkey.
    private func handlePress(id: UInt32) -> Bool {
        guard let active, active.id == id else { return false }
        active.handler()
        return true
    }
}
