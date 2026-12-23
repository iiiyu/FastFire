import AppKit
import FastFireCore

final class ResultCellView: NSTableCellView {
    static let reuseIdentifier = NSUserInterfaceItemIdentifier("ResultCell")

    private let iconView = OpaqueImageView()
    private let titleLabel = OpaqueLabel.truncatingLabel(size: 14, weight: .medium)
    private let subtitleLabel = OpaqueLabel.truncatingLabel(size: 11)
    private let hintLabel = OpaqueLabel(labelWithString: "")

    init() {
        super.init(frame: .zero)
        identifier = Self.reuseIdentifier
        hintLabel.font = .systemFont(ofSize: 12)
        hintLabel.setContentHuggingPriority(.required, for: .horizontal)
        iconView.imageScaling = .scaleProportionallyDown
        addContent()
        updateColors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var backgroundStyle: NSView.BackgroundStyle {
        didSet { updateColors() }
    }

    func configure(with result: SearchResult, row: Int, icon: NSImage?) {
        iconView.image = icon
        titleLabel.stringValue = result.title
        subtitleLabel.stringValue = result.subtitle ?? ""
        subtitleLabel.isHidden = result.subtitle?.isEmpty ?? true
        hintLabel.stringValue = Self.hint(forRow: row) ?? ""
        setAccessibilityLabel(result.spokenDescription)
    }

    static func hint(forRow row: Int) -> String? {
        row < 9 ? "⌘\(row + 1)" : nil
    }

    private func updateColors() {
        let isSelected = backgroundStyle == .emphasized
        let secondary = isSelected
            ? NSColor.alternateSelectedControlTextColor.withAlphaComponent(0.8)
            : .secondaryLabelColor
        titleLabel.textColor = isSelected ? .alternateSelectedControlTextColor : .labelColor
        subtitleLabel.textColor = secondary
        hintLabel.textColor = secondary
        iconView.contentTintColor = secondary
    }

    private func addContent() {
        let texts = NSStackView(views: [titleLabel, subtitleLabel])
        texts.orientation = .vertical
        texts.alignment = .leading
        texts.spacing = 1

        for view in [iconView, texts, hintLabel] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            view.centerYAnchor.constraint(equalTo: centerYAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 32),
            iconView.heightAnchor.constraint(equalToConstant: 32),
            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            texts.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10),
            texts.trailingAnchor.constraint(lessThanOrEqualTo: hintLabel.leadingAnchor, constant: -10),
            hintLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
        ])
    }
}

extension SearchResult {
    /// What VoiceOver reads for this result.
    var spokenDescription: String {
        [title, subtitle].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

// AppKit doesn't restore the vibrancy that a selected row's content loses, so a deselected row
// would look different from its neighbours. Without any vibrancy, all rows look the same.

private final class OpaqueLabel: NSTextField {
    override var allowsVibrancy: Bool { false }
}

private final class OpaqueImageView: NSImageView {
    override var allowsVibrancy: Bool { false }
}
