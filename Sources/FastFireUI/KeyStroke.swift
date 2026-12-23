import AppKit

/// The parts of a key event that matter for shortcuts.
struct KeyStroke: Equatable {
    let characters: String
    let keyCode: UInt16
    let modifiers: NSEvent.ModifierFlags

    init(characters: String, keyCode: UInt16 = .max, modifiers: NSEvent.ModifierFlags) {
        self.characters = characters
        self.keyCode = keyCode
        self.modifiers = modifiers.intersection([.command, .option, .control, .shift])
    }

    /// Uses `characters` rather than `charactersIgnoringModifiers`: with ⌘ held, layouts such as
    /// Russian or "Dvorak – QWERTY ⌘" report the Latin letter that shortcuts are meant to use.
    init(event: NSEvent) {
        self.init(
            characters: event.characters ?? "",
            keyCode: event.keyCode,
            modifiers: event.modifierFlags
        )
    }

    var isBackspace: Bool {
        characters == "\u{7F}" || characters == "\u{8}"
    }

    /// The digit from 1 to 9 on this key. Layouts such as AZERTY only type digits with Shift,
    /// so the position in the number row counts as well.
    var digit: Int? {
        if let typed = Int(characters) {
            return (1...9).contains(typed) ? typed : nil
        }
        return Self.numberRow.firstIndex(of: keyCode).map { $0 + 1 }
    }

    /// Virtual key codes of the keys 1 to 9, which are not in numerical order.
    private static let numberRow: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]
}
