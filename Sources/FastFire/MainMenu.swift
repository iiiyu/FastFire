import AppKit

/// An accessory app's main menu is never visible, but its shortcuts work in the app's windows.
/// It has no ⌘Q, which would be too easy to hit in the launcher.
@MainActor
enum MainMenu {
    static func make(settingsTarget: AnyObject, settingsAction: Selector) -> NSMenu {
        let settings = NSMenuItem(title: "Settings…", action: settingsAction, keyEquivalent: ",")
        settings.target = settingsTarget
        let close = NSMenuItem(title: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let submenu = NSMenu(title: "FastFire")
        submenu.items = [settings, close]
        let item = NSMenuItem()
        item.submenu = submenu
        let menu = NSMenu()
        menu.items = [item]
        return menu
    }
}
