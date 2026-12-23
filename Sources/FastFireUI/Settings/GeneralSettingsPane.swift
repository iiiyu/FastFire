import AppKit
import FastFireCore

final class GeneralSettingsPane: NSViewController {
    let recorder = HotKeyRecorderButton()
    let resetButton = NSButton(title: "Use Default", target: nil, action: nil)
    let shortcutCaption = SettingsForm.makeCaption("")
    let positionButton = NSButton(title: "Reset Position", target: nil, action: nil)
    let loginCheckbox = NSButton(checkboxWithTitle: "Open FastFire at login", target: nil, action: nil)
    let loginCaption = SettingsForm.makeCaption("Turned off in System Settings.")
    let loginSettingsButton = NSButton(title: "Open Login Items…", target: nil, action: nil)
    let englishCheckbox = NSButton(checkboxWithTitle: "Start with an English keyboard", target: nil, action: nil)

    private let services: SettingsWindowController.Services

    init(services: SettingsWindowController.Services) {
        self.services = services
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func loadView() {
        loginSettingsButton.controlSize = .small
        view = SettingsForm.makeView([
            .init(label: "Shortcut:", controls: [NSStackView(views: [recorder, resetButton]), shortcutCaption]),
            .init(label: "Keyboard:", controls: [englishCheckbox, SettingsForm.makeCaption(
                "Opens the launcher with the U.S. or ABC keyboard. You can still switch while it is open. "
                    + "Your earlier input source returns when it closes."
            )]),
            .init(label: "Position:", controls: [positionButton, SettingsForm.makeCaption(
                "Drag the launcher by its search bar or footer. It snaps to the guides."
            )]),
            .init(label: "Startup:", controls: [loginCheckbox, loginCaption, loginSettingsButton]),
        ])
        connectControls()
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        refresh()
        // The login item can change in System Settings meanwhile.
        NotificationCenter.default.addObserver(
            self, selector: #selector(refresh), name: NSApplication.didBecomeActiveNotification, object: nil
        )
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        NotificationCenter.default.removeObserver(self)
        recorder.cancel()
    }

    @objc func refresh() {
        recorder.hotKey = services.hotKey.hotKey
        resetButton.isEnabled = services.hotKey.hotKey != .default
        shortcutCaption.stringValue = services.hotKey.error?.localizedDescription
            ?? "Click, then press the keys that open FastFire."
        shortcutCaption.textColor = services.hotKey.error == nil ? .secondaryLabelColor : .systemRed
        englishCheckbox.state = services.englishInput.isEnabled ? .on : .off
        positionButton.isEnabled = !services.panelPosition.isDefault
        loginCheckbox.state = services.loginItem.isEnabled ? .on : .off
        loginCaption.isHidden = !services.loginItem.needsApproval
        loginSettingsButton.isHidden = !services.loginItem.needsApproval
    }

    private func connectControls() {
        recorder.onBegin = { [weak self] in self?.services.hotKey.suspend() }
        recorder.onEnd = { [weak self] in self?.endRecording(with: $0) }
        for (control, action) in [
            (resetButton, #selector(resetHotKey)),
            (englishCheckbox, #selector(toggleEnglishInput)),
            (positionButton, #selector(resetPosition)),
            (loginCheckbox, #selector(toggleLoginItem)),
            (loginSettingsButton, #selector(openLoginItems)),
        ] {
            control.target = self
            control.action = action
        }
    }

    private func endRecording(with hotKey: HotKey?) {
        if let hotKey {
            services.hotKey.change(to: hotKey)
        } else {
            services.hotKey.start()
        }
        refresh()
    }

    @objc private func resetHotKey() {
        recorder.cancel()
        services.hotKey.change(to: .default)
        refresh()
    }

    @objc private func toggleEnglishInput() {
        services.englishInput.isEnabled = englishCheckbox.state == .on
    }

    @objc private func resetPosition() {
        services.panelPosition.reset()
        refresh()
    }

    @objc private func toggleLoginItem() {
        do {
            try services.loginItem.setEnabled(loginCheckbox.state == .on)
        } catch {
            // If it needs the user's approval, the caption says so.
            if !services.loginItem.needsApproval { presentError(error) }
        }
        refresh()
    }

    @objc private func openLoginItems() {
        services.loginItem.openSystemSettings()
    }
}
