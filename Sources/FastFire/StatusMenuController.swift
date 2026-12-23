import AppKit
import FastFireCore

/// The menu bar item, the app's only always-visible UI.
@MainActor
final class StatusMenuController: NSObject, NSMenuDelegate {
    struct Actions {
        let open: (LauncherMode) -> Void
        let openSettings: () -> Void
    }

    private let hotKey: HotKeyController
    private let actions: Actions
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    init(hotKey: HotKeyController, actions: Actions) {
        self.hotKey = hotKey
        self.actions = actions
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "flame", accessibilityDescription: "FastFire")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    /// Rebuilt on every opening, because the shortcut can change.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.items = [
            item("Open FastFire (\(hotKey.hotKey.displayString))", #selector(openRoot)),
            item("Clipboard History", #selector(openClipboard)),
            item("Look Up Word", #selector(openDictionary)),
            .separator(),
            item("Settings…", #selector(openSettings), key: ","),
            .separator(),
            item("Quit FastFire", #selector(quit), key: "q"),
        ]
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func openRoot() { actions.open(.root) }
    @objc private func openClipboard() { actions.open(.clipboard) }
    @objc private func openDictionary() { actions.open(.dictionary) }
    @objc private func openSettings() { actions.openSettings() }
    @objc private func quit() { NSApp.terminate(nil) }
}
