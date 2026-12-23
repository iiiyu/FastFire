import AppKit

extension NSTextField {
    /// A single-line label that truncates instead of pushing its neighbours away.
    static func truncatingLabel(size: CGFloat, weight: NSFont.Weight = .regular) -> Self {
        let label = Self(labelWithString: "")
        label.font = .systemFont(ofSize: size, weight: weight)
        label.lineBreakMode = .byTruncatingTail
        label.usesSingleLineMode = true
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }
}
