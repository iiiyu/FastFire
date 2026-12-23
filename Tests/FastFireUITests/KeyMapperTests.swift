import AppKit
import FastFireCore
import Testing
@testable import FastFireUI

struct KeyMapperTests {
    private typealias Context = KeyMapper.Context

    @Test(arguments: [
        ("moveUp:", LauncherCommand.moveUp),
        ("moveDown:", .moveDown),
        ("insertNewline:", .activateSelected),
        ("insertNewlineIgnoringFieldEditor:", .activateSelected),
        ("cancelOperation:", .cancel),
    ])
    func navigationCommands(selector: String, expected: LauncherCommand) {
        #expect(KeyMapper.command(for: Selector(selector), in: Context()) == expected)
    }

    @Test(arguments: ["moveLeft:", "moveRight:", "deleteWordBackward:", "deleteForward:", "insertTab:"])
    func editingIsLeftToTheTextField(selector: String) {
        #expect(KeyMapper.command(for: Selector(selector), in: Context(mode: .clipboard)) == nil)
    }

    @Test(arguments: [
        (LauncherMode.root, true, nil),
        (.root, false, nil),
        (.clipboard, false, nil),
        (.clipboard, true, LauncherCommand.leaveMode),
        (.dictionary, true, .leaveMode),
    ])
    func backspaceLeavesAModeIfTheQueryIsEmpty(
        mode: LauncherMode, isQueryEmpty: Bool, expected: LauncherCommand?
    ) {
        let context = Context(mode: mode, isQueryEmpty: isQueryEmpty)
        #expect(KeyMapper.command(for: #selector(NSResponder.deleteBackward(_:)), in: context) == expected)
    }

    @Test(arguments: [
        "moveUp:", "moveDown:", "insertNewline:", "cancelOperation:", "deleteBackward:",
    ])
    func inputMethodKeepsItsNavigationKeys(selector: String) {
        let context = Context(mode: .clipboard, hasMarkedText: true)
        #expect(KeyMapper.command(for: Selector(selector), in: context) == nil)
    }

    @Test func inputMethodKeepsItsKeyEquivalents() {
        let context = Context(canDelete: true, hasMarkedText: true)
        for characters in ["1", "\u{7F}"] {
            let stroke = KeyStroke(characters: characters, modifiers: .command)
            #expect(KeyMapper.command(for: stroke, in: context) == nil)
        }
    }

    @Test(arguments: 1...9)
    func commandDigitActivatesARow(digit: Int) {
        let stroke = KeyStroke(characters: "\(digit)", modifiers: .command)
        #expect(KeyMapper.command(for: stroke, in: Context()) == .activateRow(digit - 1))
    }

    @Test(arguments: zip([18, 19, 20, 21, 23, 22, 26, 28, 25] as [UInt16], 0...8))
    func numberRowWorksOnLayoutsWithoutPlainDigits(keyCode: UInt16, row: Int) {
        let stroke = KeyStroke(characters: "&", keyCode: keyCode, modifiers: .command)
        #expect(KeyMapper.command(for: stroke, in: Context()) == .activateRow(row))
    }

    @Test func capsLockDoesNotMatter() {
        let stroke = KeyStroke(characters: "1", modifiers: [.command, .capsLock, .numericPad])
        #expect(KeyMapper.command(for: stroke, in: Context()) == .activateRow(0))
    }

    @Test(arguments: [
        KeyStroke(characters: "0", modifiers: .command),
        KeyStroke(characters: "1", modifiers: []),
        KeyStroke(characters: "1", modifiers: [.command, .shift]),
        KeyStroke(characters: ",", modifiers: .command),
        KeyStroke(characters: "q", modifiers: .command),
        KeyStroke(characters: "", modifiers: .command),
    ])
    func otherKeyEquivalentsPassThrough(stroke: KeyStroke) {
        #expect(KeyMapper.command(for: stroke, in: Context(canDelete: true)) == nil)
        #expect(KeyMapper.editCommand(for: stroke) == nil)
    }

    @Test func commandBackspaceDeletesOnlyDeletableResults() {
        let stroke = KeyStroke(characters: "\u{7F}", modifiers: .command)
        #expect(KeyMapper.command(for: stroke, in: Context(canDelete: true)) == .deleteSelected)
        #expect(KeyMapper.command(for: stroke, in: Context(canDelete: false)) == nil)
    }

    @Test(arguments: [
        ("a", .command, .selectAll),
        ("c", .command, .copy),
        ("v", .command, .paste),
        ("x", .command, .cut),
        ("z", .command, .undo),
        ("z", [.command, .shift], .redo),
        ("Z", [.command, .shift], .redo),
    ] as [(String, NSEvent.ModifierFlags, EditCommand)])
    func editShortcuts(characters: String, modifiers: NSEvent.ModifierFlags, expected: EditCommand) {
        let stroke = KeyStroke(characters: characters, modifiers: modifiers)
        #expect(KeyMapper.editCommand(for: stroke) == expected)
    }

    @Test(arguments: [.control, .option, [], [.command, .option]] as [NSEvent.ModifierFlags])
    func editShortcutsNeedExactlyCommand(modifiers: NSEvent.ModifierFlags) {
        #expect(KeyMapper.editCommand(for: KeyStroke(characters: "a", modifiers: modifiers)) == nil)
    }
}
