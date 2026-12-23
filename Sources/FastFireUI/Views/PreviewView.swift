import AppKit

/// Scrollable, selectable text of the selected result.
final class PreviewView: NSScrollView {
    let textView = PreviewTextView(usingTextLayoutManager: true)
    private var detail = ""

    init() {
        super.init(frame: .zero)
        configureTextView()
        documentView = textView
        drawsBackground = false
        hasVerticalScroller = true
        autohidesScrollers = true
        scrollerStyle = .overlay
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func setDetail(_ newDetail: String) {
        guard newDetail != detail else { return }
        detail = newDetail
        textView.string = PreviewText.make(from: newDetail)
        textView.scroll(.zero)
    }

    private func configureTextView() {
        textView.isEditable = false
        textView.isRichText = false
        textView.drawsBackground = false
        textView.font = .systemFont(ofSize: 13)
        textView.textColor = .labelColor
        textView.textContainerInset = NSSize(width: 11, height: 14)
        textView.isVerticallyResizable = true
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        textView.autoresizingMask = .width
        textView.textContainer?.widthTracksTextView = true
        textView.setAccessibilityLabel("Preview")
    }
}

/// Takes the focus when clicked, so that ⌘C copies the selection, but hands typing
/// back to the search field.
final class PreviewTextView: NSTextView {
    var onKeyDown: ((NSEvent) -> Void)?
    var onPaste: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        guard let onKeyDown, !event.modifierFlags.contains(.command) else {
            return super.keyDown(with: event)
        }
        onKeyDown(event)
    }

    override func paste(_ sender: Any?) {
        onPaste?()
    }
}
