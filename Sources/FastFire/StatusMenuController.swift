import AppKit
import FastFireCore
import ServiceManagement

/// The menu bar item: the app's only always-visible UI, and its settings.
@MainActor
final class StatusMenuController: NSObject, NSMenuDelegate {
    struct Actions {
        let open: (LauncherMode) -> Void
        let clearClipboard: () -> Void
        /// Returns whether the shortcut could be registered.
        let selectHotKey: (HotKey) -> Bool
    }

    private let actions: Actions
    private let englishInput: EnglishInput
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var hotKey: HotKey

    init(hotKey: HotKey, englishInput: EnglishInput, actions: Actions) {
        self.hotKey = hotKey
        self.englishInput = englishInput
        self.actions = actions
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "flame", accessibilityDescription: "FastFire")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    /// Rebuilt on every opening, because the login item can also change in System Settings.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.items = [
            item("Open FastFire (\(hotKey.displayString))", #selector(openRoot)),
            item("Clipboard History", #selector(openClipboard)),
            item("Look Up Word", #selector(openDictionary)),
            .separator(),
            shortcutItem(),
            englishInputItem(),
            loginItem(),
            item("Clear Clipboard History…", #selector(clearClipboard)),
            .separator(),
            item("Quit FastFire", #selector(quit)),
        ]
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func shortcutItem() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.items = HotKey.presets.map { preset in
            let item = item(preset.displayString, #selector(selectShortcut))
            item.representedObject = preset
            item.state = preset == hotKey ? .on : .off
            return item
        }
        let parent = NSMenuItem(title: "Shortcut", action: nil, keyEquivalent: "")
        parent.submenu = submenu
        return parent
    }

    private func englishInputItem() -> NSMenuItem {
        let item = item("Start with English Keyboard", #selector(toggleEnglishInput))
        item.state = englishInput.isEnabled ? .on : .off
        return item
    }

    private func loginItem() -> NSMenuItem {
        let item = item("Launch at Login", #selector(toggleLaunchAtLogin))
        item.state = SMAppService.mainApp.status == .enabled ? .on : .off
        return item
    }

    @objc private func openRoot() { actions.open(.root) }
    @objc private func openClipboard() { actions.open(.clipboard) }
    @objc private func openDictionary() { actions.open(.dictionary) }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func toggleEnglishInput() { englishInput.isEnabled.toggle() }

    @objc private func selectShortcut(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? HotKey, actions.selectHotKey(choice) else { return }
        hotKey = choice
    }

    @objc private func clearClipboard() {
        let alert = NSAlert()
        alert.messageText = "Clear the clipboard history?"
        alert.informativeText = "This can't be undone."
        alert.addButton(withTitle: "Clear").hasDestructiveAction = true
        alert.addButton(withTitle: "Cancel")
        if alert.runInFront() == .alertFirstButtonReturn { actions.clearClipboard() }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            NSAlert(error: error).runInFront()
        }
    }
}
