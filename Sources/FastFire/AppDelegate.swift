import AppKit
import FastFireCore
import FastFireUI

/// Creates the services, wires them together and owns their lifetime.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let appIndex = AppIndex()
    private let clipboardStore = ClipboardStore(fileURL: ClipboardStore.defaultFileURL)
    private let hotKeyCenter = HotKeyCenter()
    private let hotKeyPreference = HotKeyPreference()
    private lazy var clipboardMonitor = ClipboardMonitor(store: clipboardStore)
    private lazy var panel = makePanel()
    private var statusMenu: StatusMenuController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        appIndex.onChange = { [weak self] in self?.panel.reload() }
        appIndex.start()
        clipboardMonitor.start()
        statusMenu = makeStatusMenu()
        if !register(hotKeyPreference.hotKey) {
            showHotKeyError(hotKeyPreference.hotKey)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        clipboardMonitor.stop()
        clipboardStore.flush()
        appIndex.stop()
    }

    /// Opening the app again from Finder shows the panel, in case the shortcut is taken.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        panel.show()
        return false
    }

    private func makePanel() -> LauncherPanelController {
        let usage = UsageStore()
        let searcher = SearchCoordinator(providers: .init(
            calculator: CalculatorProvider(),
            apps: AppProvider(index: appIndex, usage: usage),
            commands: CommandProvider(),
            webSearch: WebSearchProvider(),
            clipboard: ClipboardProvider(store: clipboardStore),
            dictionary: DictionaryProvider()
        ))
        let performer = ActionPerformer(
            usage: usage,
            clipboardStore: clipboardStore,
            clipboardWriter: ClipboardWriter(store: clipboardStore)
        )
        return LauncherPanelController(searcher: searcher, performer: performer)
    }

    private func makeStatusMenu() -> StatusMenuController {
        StatusMenuController(hotKey: hotKeyPreference.hotKey, actions: .init(
            open: { [weak self] mode in self?.panel.show(mode: mode) },
            clearClipboard: { [weak self] in self?.clearClipboard() },
            selectHotKey: { [weak self] hotKey in self?.selectHotKey(hotKey) ?? false }
        ))
    }

    private func clearClipboard() {
        clipboardStore.clear()
        panel.reload()
    }

    private func selectHotKey(_ hotKey: HotKey) -> Bool {
        guard register(hotKey) else {
            showHotKeyError(hotKey)
            return false
        }
        hotKeyPreference.hotKey = hotKey
        return true
    }

    private func register(_ hotKey: HotKey) -> Bool {
        do {
            try hotKeyCenter.register(hotKey) { [weak self] in self?.panel.toggle() }
            return true
        } catch {
            return false
        }
    }

    private func showHotKeyError(_ hotKey: HotKey) {
        let alert = NSAlert()
        alert.messageText = "\(hotKey.displayString) is not available"
        alert.informativeText = "Another app may be using it. Choose a different shortcut from the FastFire menu."
        NSApp.activate()
        alert.runModal()
    }
}
