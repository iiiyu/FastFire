import AppKit

/// A borderless panel that takes the keyboard without activating the app, so the
/// frontmost app stays active and gets the focus back as soon as the panel closes.
final class LauncherPanel: NSPanel {
    /// Returns whether it handled the key equivalent.
    var onKeyEquivalent: ((KeyStroke) -> Bool)?
    /// Called after an undo or redo, for which text fields don't report a change.
    var onUndoOrRedo: (() -> Void)?

    /// Called before a click reaches the views. Returns whether it handled the click.
    var onMouseDown: ((NSEvent) -> Bool)?

    init(contentView: NSView) {
        super.init(
            contentRect: contentView.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        self.contentView = contentView
        title = "FastFire"
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        // The app is never active, so the default would keep the panel hidden.
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown, onMouseDown?(event) == true { return }
        super.sendEvent(event)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    var isComposingText: Bool {
        (firstResponder as? NSTextView)?.hasMarkedText() ?? false
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown else { return super.performKeyEquivalent(with: event) }
        let stroke = KeyStroke(event: event)
        if onKeyEquivalent?(stroke) == true { return true }
        if let command = KeyMapper.editCommand(for: stroke), perform(command) { return true }
        return super.performKeyEquivalent(with: event)
    }

    /// Stands in for the Edit menu, which an accessory app doesn't have.
    private func perform(_ command: EditCommand) -> Bool {
        guard let firstResponder else { return false }
        switch command {
        case .selectAll: return firstResponder.tryToPerform(#selector(NSText.selectAll(_:)), with: nil)
        case .copy: return firstResponder.tryToPerform(#selector(NSText.copy(_:)), with: nil)
        case .paste: return firstResponder.tryToPerform(#selector(NSText.paste(_:)), with: nil)
        case .cut: return firstResponder.tryToPerform(#selector(NSText.cut(_:)), with: nil)
        case .undo: firstResponder.undoManager?.undo()
        case .redo: firstResponder.undoManager?.redo()
        }
        onUndoOrRedo?()
        return true
    }
}
