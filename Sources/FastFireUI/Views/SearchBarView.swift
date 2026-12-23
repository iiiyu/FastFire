import AppKit
import FastFireCore

/// Magnifier, mode chip and the search field.
final class SearchBarView: NSView {
    let field = NSTextField()
    private let chip = ModeChipView()

    init() {
        super.init(frame: .zero)
        configureField()
        let stack = NSStackView(views: [Self.makeMagnifier(), chip, field])
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        setMode(.root)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func setMode(_ mode: LauncherMode) {
        chip.title = mode.chipTitle ?? ""
        chip.isHidden = mode.chipTitle == nil
        field.placeholderString = mode.placeholder
        field.setAccessibilityLabel(mode.chipTitle.map { "Search \($0)" } ?? "Search")
    }

    /// Leaves the field alone if it already shows `query`, as is the case while the user types:
    /// replacing the text would break an input method's composition.
    func setQuery(_ query: String) {
        guard field.stringValue != query else { return }
        field.stringValue = query
        // The recorded edits refer to text that no longer exists.
        field.currentEditor()?.undoManager?.removeAllActions()
        moveInsertionPointToEnd()
    }

    func focus() {
        window?.makeFirstResponder(field)
        moveInsertionPointToEnd()
    }

    private func moveInsertionPointToEnd() {
        guard let editor = field.currentEditor() else { return }
        editor.selectedRange = NSRange(location: (editor.string as NSString).length, length: 0)
    }

    private func configureField() {
        field.font = .systemFont(ofSize: 22)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.lineBreakMode = .byTruncatingTail
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.isAutomaticTextCompletionEnabled = false
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }

    private static func makeMagnifier() -> NSView {
        let view = NSImageView()
        view.image = NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)
        view.symbolConfiguration = .init(pointSize: 20, weight: .medium)
        view.contentTintColor = .secondaryLabelColor
        view.setAccessibilityElement(false)
        view.setContentHuggingPriority(.required, for: .horizontal)
        return view
    }
}
