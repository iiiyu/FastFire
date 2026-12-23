import AppKit
import FastFireCore

/// Shows a hotkey. Click it, then press the new one.
final class HotKeyRecorderButton: NSButton {
    var hotKey = HotKey.default { didSet { updateTitle() } }
    /// Called when recording starts, for the current hotkey to be let through.
    var onBegin: (() -> Void)?
    /// Called when recording ends, with nil if the user cancelled it.
    var onEnd: ((HotKey?) -> Void)?

    private(set) var isRecording = false
    private var keyMonitor: Any?

    init() {
        super.init(frame: .zero)
        bezelStyle = .rounded
        target = self
        action = #selector(toggleRecording)
        setAccessibilityLabel("Shortcut")
        widthAnchor.constraint(greaterThanOrEqualToConstant: 150).isActive = true
        updateTitle()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    /// Closing or leaving the window must not leave the hotkey suspended.
    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        let center = NotificationCenter.default
        center.removeObserver(self, name: NSWindow.didResignKeyNotification, object: nil)
        guard let newWindow else { return cancel() }
        center.addObserver(
            self, selector: #selector(cancel), name: NSWindow.didResignKeyNotification, object: newWindow
        )
    }

    @objc func toggleRecording() {
        if isRecording {
            cancel()
        } else {
            begin()
        }
    }

    @objc func cancel() {
        end(with: nil)
    }

    func handle(_ event: NSEvent) {
        switch HotKeyRecording(keyCode: UInt32(event.keyCode), modifiers: .init(event.modifierFlags)) {
        case .recorded(let hotKey): end(with: hotKey)
        case .cancelled: cancel()
        case .needsModifier: NSSound.beep()
        }
    }

    private func begin() {
        isRecording = true
        updateTitle()
        onBegin?()
        // Before the window, which would treat ⌘W or Space as its own.
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event)
            return nil
        }
    }

    private func end(with hotKey: HotKey?) {
        guard isRecording else { return }
        isRecording = false
        keyMonitor.map(NSEvent.removeMonitor)
        keyMonitor = nil
        updateTitle()
        onEnd?(hotKey)
    }

    private func updateTitle() {
        title = isRecording ? "Type a shortcut…" : hotKey.displayString
        setAccessibilityValue(title)
    }
}

extension HotKey.Modifiers {
    init(_ flags: NSEvent.ModifierFlags) {
        self = []
        if flags.contains(.command) { insert(.command) }
        if flags.contains(.option) { insert(.option) }
        if flags.contains(.control) { insert(.control) }
        if flags.contains(.shift) { insert(.shift) }
    }
}
