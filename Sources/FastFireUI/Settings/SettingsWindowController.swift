import AppKit
import FastFireCore

/// The Settings window, with a toolbar button for each pane.
@MainActor
public final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    public struct Services {
        let hotKey: HotKeyController
        let englishInput: EnglishInput
        let panelPosition: PanelPositionPreference
        let loginItem: any LoginItem
        let clipboard: ClipboardRecorder

        public init(
            hotKey: HotKeyController,
            englishInput: EnglishInput,
            panelPosition: PanelPositionPreference,
            loginItem: any LoginItem,
            clipboard: ClipboardRecorder
        ) {
            self.hotKey = hotKey
            self.englishInput = englishInput
            self.panelPosition = panelPosition
            self.loginItem = loginItem
            self.clipboard = clipboard
        }
    }

    let tabs = NSTabViewController()

    public init(services: Services) {
        tabs.tabStyle = .toolbar
        tabs.tabViewItems = [
            Self.tab("General", symbol: "gearshape", GeneralSettingsPane(services: services)),
            Self.tab("Clipboard", symbol: "doc.on.clipboard", ClipboardSettingsPane(recorder: services.clipboard)),
            Self.tab("About", symbol: "info.circle", AboutPane()),
        ]
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.collectionBehavior = .moveToActiveSpace
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        // Until its first layout, the window has the tab view controller's arbitrary size.
        window.layoutIfNeeded()
        window.setContentSize(SettingsForm.paneSize)
        window.center()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    public func show() {
        NSApplication.shared.activate()
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        // macOS may decline the activation, which would leave the window behind other apps.
        window?.orderFrontRegardless()
    }

    public func windowWillClose(_ notification: Notification) {
        // The window still counts as open until this returns.
        DispatchQueue.main.async { AppFocus.yieldIfUnused() }
    }

    private static func tab(_ title: String, symbol: String, _ pane: NSViewController) -> NSTabViewItem {
        pane.title = title
        let item = NSTabViewItem(viewController: pane)
        item.label = title
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        return item
    }
}
