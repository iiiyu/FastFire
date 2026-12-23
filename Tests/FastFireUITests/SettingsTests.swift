import AppKit
import Testing
@testable import FastFireCore
@testable import FastFireUI

@MainActor
private final class AcceptingRegistrar: HotKeyRegistering {
    private final class Registration {}
    var onPress: ((UInt32) -> Bool)?
    var rejected: Set<HotKey> = []

    func register(_ hotKey: HotKey, id: UInt32) throws -> AnyObject {
        if rejected.contains(hotKey) { throw HotKeyError.usedBySystem(hotKey) }
        return Registration()
    }
}

@MainActor
private final class FakeLoginItem: LoginItem {
    var isEnabled = false
    var needsApproval = false
    private(set) var openCount = 0

    func setEnabled(_ isEnabled: Bool) throws { self.isEnabled = isEnabled }
    func openSystemSettings() { openCount += 1 }
}

private struct NoInputSources: InputSources {
    var currentID: String? { nil }
    var asciiLayoutIDs: [String] { [] }
    func select(id: String) {}
}

/// Uses the real panes in a window that never appears.
@MainActor
struct SettingsTests {
    private let suite: TemporaryDefaults
    private let position: PanelPositionPreference
    private let registrar = AcceptingRegistrar()
    private let loginItem = FakeLoginItem()
    private let hotKey: HotKeyController
    private let englishInput: EnglishInput
    private let clipboard: ClipboardRecorder
    private let settings: SettingsWindowController

    init() throws {
        suite = try TemporaryDefaults()
        let defaults = suite.defaults
        position = PanelPositionPreference(defaults: defaults)
        hotKey = HotKeyController(
            center: HotKeyCenter(registrar: registrar),
            preference: HotKeyPreference(defaults: defaults)
        )
        englishInput = EnglishInput(defaults: defaults, sources: NoInputSources(), settleDelay: .zero)
        let store = ClipboardStore(fileURL: nil)
        let monitor = ClipboardMonitor(store: store, pasteboard: NSPasteboard.withUniqueName(), interval: 3600)
        clipboard = ClipboardRecorder(store: store, monitor: monitor, defaults: defaults)
        settings = SettingsWindowController(services: .init(
            hotKey: hotKey, englishInput: englishInput, panelPosition: position,
            loginItem: loginItem, clipboard: clipboard
        ))
    }

    private func pane<Pane: NSViewController>(_ type: Pane.Type) throws -> Pane {
        let pane = try #require(settings.tabs.tabViewItems.compactMap { $0.viewController as? Pane }.first)
        pane.loadViewIfNeeded()
        return pane
    }

    private func key(_ code: UInt16, _ flags: NSEvent.ModifierFlags) throws -> NSEvent {
        try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0,
            context: nil, characters: "k", charactersIgnoringModifiers: "k", isARepeat: false, keyCode: code
        ))
    }

    @Test func hasATabForEachPane() {
        #expect(settings.tabs.tabViewItems.map(\.label) == ["General", "Clipboard", "About"])
        #expect(settings.window?.styleMask == [.titled, .closable])
    }

    @Test func windowFitsThePanesFromTheStart() {
        #expect(settings.window?.contentLayoutRect.size == SettingsForm.paneSize)
    }

    @Test func recordsAShortcut() throws {
        let general = try pane(GeneralSettingsPane.self)
        general.refresh()
        #expect(general.recorder.title == "⌥Space")
        general.recorder.toggleRecording()
        #expect(general.recorder.title == "Type a shortcut…")
        // Not enough for a shortcut, so it keeps waiting.
        general.recorder.handle(try key(40, .shift))
        #expect(general.recorder.isRecording)
        general.recorder.handle(try key(40, [.command, .shift]))
        #expect(!general.recorder.isRecording)
        #expect(general.recorder.title == "⇧⌘K")
        #expect(hotKey.hotKey.displayString == "⇧⌘K")
        #expect(general.resetButton.isEnabled)
        general.resetButton.performClick(nil)
        #expect(hotKey.hotKey == .default)
    }

    @Test func escapeCancelsRecording() throws {
        let general = try pane(GeneralSettingsPane.self)
        general.recorder.toggleRecording()
        general.recorder.handle(try key(53, []))
        #expect(!general.recorder.isRecording)
        #expect(hotKey.hotKey == .default)
    }

    @Test func showsWhyAShortcutFailed() throws {
        let general = try pane(GeneralSettingsPane.self)
        registrar.rejected = [HotKey(keyCode: 40, modifiers: .command)]
        general.recorder.toggleRecording()
        general.recorder.handle(try key(40, .command))
        #expect(general.shortcutCaption.stringValue == "macOS already uses ⌘K.")
        #expect(general.recorder.title == "⌥Space")
    }

    @Test func togglesGeneralOptions() throws {
        let general = try pane(GeneralSettingsPane.self)
        general.refresh()
        general.englishCheckbox.performClick(nil)
        general.loginCheckbox.performClick(nil)
        #expect(englishInput.isEnabled)
        #expect(loginItem.isEnabled)
        #expect(general.loginSettingsButton.isHidden)
        loginItem.needsApproval = true
        general.refresh()
        #expect(!general.loginCaption.isHidden)
        general.loginSettingsButton.performClick(nil)
        #expect(loginItem.openCount == 1)
    }

    @Test func resetsThePosition() throws {
        position.position = PanelPosition(centerFraction: 0.3, topGapFraction: 0.1)
        let general = try pane(GeneralSettingsPane.self)
        general.refresh()
        #expect(general.positionButton.isEnabled)
        general.positionButton.performClick(nil)
        #expect(position.isDefault)
        #expect(!general.positionButton.isEnabled)
    }

    @Test func changesClipboardOptions() throws {
        let pane = try pane(ClipboardSettingsPane.self)
        clipboard.store.add(.text("a"), sourceApp: nil, at: Date())
        pane.refresh()
        #expect(pane.limitPopUp.titleOfSelectedItem == "200 entries")
        #expect(pane.clearButton.isEnabled)
        pane.recordCheckbox.performClick(nil)
        #expect(!clipboard.isRecording)
        pane.limitPopUp.selectItem(withTag: 500)
        pane.limitPopUp.sendAction(pane.limitPopUp.action, to: pane.limitPopUp.target)
        #expect(clipboard.limit == 500)
        pane.clear()
        #expect(clipboard.store.items.isEmpty)
        #expect(!pane.clearButton.isEnabled)
    }

    @Test(arguments: [
        (["CFBundleShortVersionString": "1.2", "CFBundleVersion": "3"], "Version 1.2 (3)"),
        (["CFBundleShortVersionString": "1.2"], "Version 1.2"),
        ([:], "Development build"),
    ] as [([String: String], String)])
    func versionText(info: [String: String], expected: String) {
        #expect(AboutPane.versionText(info: info) == expected)
    }

    @Test func hiddenWindowsDoNotKeepTheFocus() throws {
        #expect(!AppFocus.hasOpenWindow(in: [try #require(settings.window)]))
    }
}
