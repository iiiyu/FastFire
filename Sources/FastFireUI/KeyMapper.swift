import AppKit
import FastFireCore

/// Translates key presses into launcher commands. Nil means the key isn't ours
/// and has to take its normal course.
enum KeyMapper {
    struct Context: Equatable {
        var mode = LauncherMode.root
        var isQueryEmpty = true
        var canDelete = false
        /// An input method is composing, so every key belongs to it.
        var hasMarkedText = false
    }

    /// Maps the commands that the text system derives from plain keys. ⌃P and ⌃N arrive
    /// as `moveUp:` and `moveDown:`, courtesy of the standard key bindings.
    static func command(for selector: Selector, in context: Context) -> LauncherCommand? {
        guard !context.hasMarkedText else { return nil }
        switch selector {
        case #selector(NSResponder.moveUp(_:)):
            return .moveUp
        case #selector(NSResponder.moveDown(_:)):
            return .moveDown
        case #selector(NSResponder.insertNewline(_:)),
             #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)):
            return .activateSelected
        case #selector(NSResponder.cancelOperation(_:)):
            return .cancel
        case #selector(NSResponder.deleteBackward(_:)) where context.isQueryEmpty && context.mode != .root:
            return .leaveMode
        default:
            return nil
        }
    }

    /// Maps key equivalents, which never reach the text system as commands.
    static func command(for stroke: KeyStroke, in context: Context) -> LauncherCommand? {
        guard !context.hasMarkedText, stroke.modifiers == .command else { return nil }
        if stroke.isBackspace {
            return context.canDelete ? .deleteSelected : nil
        }
        return stroke.digit.map { .activateRow($0 - 1) }
    }

    /// Maps the shortcuts that an Edit menu would provide if the app had one.
    static func editCommand(for stroke: KeyStroke) -> EditCommand? {
        switch (stroke.characters.lowercased(), stroke.modifiers) {
        case ("a", .command): .selectAll
        case ("c", .command): .copy
        case ("v", .command): .paste
        case ("x", .command): .cut
        case ("z", .command): .undo
        case ("z", [.command, .shift]): .redo
        default: nil
        }
    }
}

enum EditCommand: Equatable, Sendable {
    case selectAll, copy, paste, cut, undo, redo
}
