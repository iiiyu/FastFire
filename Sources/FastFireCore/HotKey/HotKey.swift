import Carbon.HIToolbox

/// A key combination that works while any app is active.
public struct HotKey: Codable, Equatable, Hashable, Sendable {
    public struct Modifiers: OptionSet, Codable, Hashable, Sendable {
        public let rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public static let command = Modifiers(rawValue: 1 << 0)
        public static let option = Modifiers(rawValue: 1 << 1)
        public static let control = Modifiers(rawValue: 1 << 2)
        public static let shift = Modifiers(rawValue: 1 << 3)
    }

    /// A virtual key code, such as `kVK_Space`.
    public let keyCode: UInt32
    public let modifiers: Modifiers

    public init(keyCode: UInt32, modifiers: Modifiers) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }
}

extension HotKey {
    public static let `default` = space(.option)

    public static let presets: [HotKey] = [
        .default,
        space(.control),
        space([.shift, .command]),
        space([.option, .command]),
    ]

    private static func space(_ modifiers: Modifiers) -> HotKey {
        HotKey(keyCode: UInt32(kVK_Space), modifiers: modifiers)
    }

    /// For example "⌥Space".
    public var displayString: String {
        modifiers.displayString + KeyName.name(for: keyCode)
    }

    /// Without a modifier, a global hotkey would swallow ordinary typing.
    var isUsable: Bool {
        !modifiers.isDisjoint(with: [.command, .option, .control])
    }
}

extension HotKey.Modifiers {
    /// In the order that macOS menus use.
    private static let descriptions: [(modifier: Self, symbol: String, carbonFlag: Int)] = [
        (.control, "⌃", controlKey),
        (.option, "⌥", optionKey),
        (.shift, "⇧", shiftKey),
        (.command, "⌘", cmdKey),
    ]

    public var displayString: String {
        Self.descriptions.filter { contains($0.modifier) }.map(\.symbol).joined()
    }

    /// The flags that `RegisterEventHotKey` expects.
    public var carbonFlags: UInt32 {
        Self.descriptions
            .filter { contains($0.modifier) }
            .reduce(0) { $0 | UInt32($1.carbonFlag) }
    }

    public init(carbonFlags: UInt32) {
        self = Self.descriptions
            .filter { carbonFlags & UInt32($0.carbonFlag) != 0 }
            .reduce(into: []) { $0.insert($1.modifier) }
    }
}
