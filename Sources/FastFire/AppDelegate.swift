import AppKit
import FastFireCore
import FastFireUI

/// Creates the services, wires them together and owns their lifetime.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let appIndex = AppIndex()
    private let clipboard = ClipboardRecorder()
    private let hotKey = HotKeyController()
    private let englishInput = EnglishInput()
    private let panelPosition = PanelPositionPreference()
    private lazy var panel = makePanel()
    private lazy var settings = SettingsWindowController(services: .init(
        hotKey: hotKey,
        englishInput: englishInput,
        panelPosition: panelPosition,
        loginItem: SystemLoginItem(),
        clipboard: clipboard
    ))
    private var statusMenu: StatusMenuController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make(settingsTarget: self, settingsAction: #selector(openSettings))
        appIndex.onChange = { [weak self] in self?.panel.reload() }
        appIndex.start()
        clipboard.start()
        statusMenu = makeStatusMenu()
        startHotKey()
    }

    func applicationWillTerminate(_ notification: Notification) {
        englishInput.end()
        clipboard.stop()
        appIndex.stop()
    }

    /// Opening the app again from Finder shows the panel, in case the shortcut is taken.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        panel.show()
        return false
    }

    @objc private func openSettings() {
        settings.show()
    }

    /// If the shortcut doesn't work, Settings shows why and lets the user choose another one.
    private func startHotKey() {
        hotKey.onPress = { [weak self] in self?.panel.toggle() }
        hotKey.start()
        if hotKey.error != nil { openSettings() }
    }

    private func makePanel() -> LauncherPanelController {
        let usage = UsageStore()
        let searcher = SearchCoordinator(providers: .init(
            calculator: CalculatorProvider(),
            apps: AppProvider(index: appIndex, usage: usage),
            commands: CommandProvider(),
            webSearch: WebSearchProvider(),
            clipboard: ClipboardProvider(store: clipboard.store),
            dictionary: DictionaryProvider()
        ))
        let performer = ActionPerformer(
            usage: usage,
            clipboardStore: clipboard.store,
            clipboardWriter: ClipboardWriter(store: clipboard.store),
            openSettings: { [weak self] in self?.openSettings() }
        )
        let panel = LauncherPanelController(searcher: searcher, performer: performer, position: panelPosition)
        panel.onShow = { [englishInput] in englishInput.begin() }
        panel.onHide = { [englishInput] in englishInput.end() }
        return panel
    }

    private func makeStatusMenu() -> StatusMenuController {
        StatusMenuController(hotKey: hotKey, actions: .init(
            open: { [weak self] mode in self?.panel.show(mode: mode) },
            openSettings: { [weak self] in self?.openSettings() }
        ))
    }
}
