import AppKit

/// Shows which keys do what.
final class FooterView: NSView {
    private let leadingStack = NSStackView()
    private let trailingStack = NSStackView()
    private var leading: [KeyHint] = []
    private var trailing: [KeyHint] = []

    init() {
        super.init(frame: .zero)
        for stack in [leadingStack, trailingStack] {
            stack.spacing = 16
            stack.translatesAutoresizingMaskIntoConstraints = false
            addSubview(stack)
            stack.centerYAnchor.constraint(equalTo: centerYAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            leadingStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            trailingStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.separatorColor.setFill()
        NSRect(x: 0, y: bounds.maxY - 1, width: bounds.width, height: 1).fill()
    }

    func setHints(leading: [KeyHint], trailing: [KeyHint]) {
        if leading != self.leading {
            self.leading = leading
            leadingStack.setViews(leading.map(Self.makeView), in: .leading)
        }
        if trailing != self.trailing {
            self.trailing = trailing
            trailingStack.setViews(trailing.map(Self.makeView), in: .trailing)
        }
    }

    private static func makeView(for hint: KeyHint) -> NSView {
        let key = NSTextField(labelWithString: hint.key)
        key.font = .systemFont(ofSize: 11, weight: .semibold)
        key.textColor = .secondaryLabelColor
        let label = NSTextField(labelWithString: hint.label)
        label.font = .systemFont(ofSize: 11)
        label.textColor = .secondaryLabelColor
        let stack = NSStackView(views: [key, label])
        stack.spacing = 5
        return stack
    }
}
