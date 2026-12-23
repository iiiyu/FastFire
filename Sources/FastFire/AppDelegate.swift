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
    private let englishInput = EnglishInput()
    private lazy var clipboardMonitor = ClipboardMonitor(store: clipboardStore)
    private lazy var panel = makePanel()
    private var statusMenu: StatusMenuController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        appIndex.onChange = { [weak self] in self?.panel.reload() }
        appIndex.start()
        clipboardMonitor.start()
        statusMenu = makeStatusMenu()
        _ = register(hotKeyPreference.hotKey)
    }

    func applicationWillTerminate(_ notification: Notification) {
        englishInput.end()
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
        let panel = LauncherPanelController(searcher: searcher, performer: performer)
        panel.onShow = { [englishInput] in englishInput.begin() }
        panel.onHide = { [englishInput] in englishInput.end() }
        return panel
    }

    private func makeStatusMenu() -> StatusMenuController {
        StatusMenuController(hotKey: hotKeyPreference.hotKey, englishInput: englishInput, actions: .init(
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
        guard register(hotKey) else { return false }
        hotKeyPreference.hotKey = hotKey
        return true
    }

    /// Tells the user if it fails; the earlier shortcut then keeps working.
    private func register(_ hotKey: HotKey) -> Bool {
        do {
            try hotKeyCenter.register(hotKey) { [weak self] in self?.panel.toggle() }
            return true
        } catch {
            showHotKeyError(error)
            return false
        }
    }

    private func showHotKeyError(_ error: any Error) {
        let alert = NSAlert()
        alert.messageText = "The shortcut is not available"
        alert.informativeText = "\(error.localizedDescription) Choose a different one from the FastFire menu."
        alert.runInFront()
    }
}
