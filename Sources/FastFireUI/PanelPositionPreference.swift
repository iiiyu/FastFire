import Foundation

/// Remembers where the user dragged the launcher.
@MainActor
public final class PanelPositionPreference {
    static let key = "launcherPosition"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var isDefault: Bool { position == .default }

    public func reset() {
        defaults.removeObject(forKey: Self.key)
    }

    var position: PanelPosition {
        get {
            defaults.data(forKey: Self.key)
                .flatMap { try? JSONDecoder().decode(PanelPosition.self, from: $0) } ?? .default
        }
        set {
            defaults.set(try? JSONEncoder().encode(newValue), forKey: Self.key)
        }
    }
}
