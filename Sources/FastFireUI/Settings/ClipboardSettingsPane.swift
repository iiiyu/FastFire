import AppKit
import FastFireCore

final class ClipboardSettingsPane: NSViewController {
    let recordCheckbox = NSButton(checkboxWithTitle: "Record what I copy", target: nil, action: nil)
    let limitPopUp = NSPopUpButton()
    let clearButton = NSButton(title: "Clear History…", target: nil, action: nil)

    private let recorder: ClipboardRecorder

    init(recorder: ClipboardRecorder) {
        self.recorder = recorder
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func loadView() {
        for limit in ClipboardRecorder.limits {
            limitPopUp.addItem(withTitle: "\(limit) entries")
            limitPopUp.lastItem?.tag = limit
        }
        view = SettingsForm.makeView([
            .init(label: "History:", controls: [recordCheckbox, SettingsForm.makeCaption(
                "Text and files only. Entries that password managers mark as concealed are never recorded."
            )]),
            .init(label: "Keep:", controls: [limitPopUp, SettingsForm.makeCaption(
                "Choosing fewer entries deletes the oldest ones."
            )]),
            .init(label: "", controls: [clearButton]),
        ])
        for (control, action) in [
            (recordCheckbox, #selector(toggleRecording)),
            (limitPopUp, #selector(changeLimit)),
            (clearButton, #selector(confirmClearing)),
        ] {
            control.target = self
            control.action = action
        }
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        refresh()
    }

    func refresh() {
        recordCheckbox.state = recorder.isRecording ? .on : .off
        limitPopUp.selectItem(withTag: recorder.limit)
        clearButton.isEnabled = !recorder.store.items.isEmpty
    }

    func clear() {
        recorder.store.clear()
        refresh()
    }

    @objc private func toggleRecording() {
        recorder.isRecording = recordCheckbox.state == .on
    }

    @objc private func changeLimit() {
        recorder.limit = limitPopUp.selectedTag()
    }

    @objc private func confirmClearing() {
        guard let window = view.window else { return }
        let alert = NSAlert()
        alert.messageText = "Clear the clipboard history?"
        alert.informativeText = "This can't be undone."
        alert.addButton(withTitle: "Clear").hasDestructiveAction = true
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { [weak self] response in
            if response == .alertFirstButtonReturn { self?.clear() }
        }
    }
}
