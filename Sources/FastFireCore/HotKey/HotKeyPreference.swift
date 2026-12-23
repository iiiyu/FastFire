import Foundation

/// The hotkey chosen by the user.
@MainActor
public final class HotKeyPreference {
    static let key = "hotKey"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// `HotKey.default` if nothing usable is stored.
    public var hotKey: HotKey {
        get { storedHotKey ?? .default }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: Self.key) }
    }

    private var storedHotKey: HotKey? {
        guard let data = defaults.data(forKey: Self.key),
              let hotKey = try? JSONDecoder().decode(HotKey.self, from: data),
              hotKey.isUsable
        else { return nil }
        return hotKey
    }
}
