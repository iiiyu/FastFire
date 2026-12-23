import AppKit

/// The usual layout of a settings pane: labels on the left, their controls on the right.
@MainActor
enum SettingsForm {
    static let paneSize = NSSize(width: 520, height: 350)

    struct Row {
        let label: String
        let controls: [NSView]
    }

    static func makeView(_ rows: [Row]) -> NSView {
        let grid = NSGridView(views: rows.map { [makeLabel($0.label), makeStack($0.controls)] })
        grid.rowAlignment = .firstBaseline
        grid.column(at: 0).xPlacement = .trailing
        grid.column(at: 1).width = 330
        grid.columnSpacing = 10
        grid.rowSpacing = 20
        let view = NSView(frame: NSRect(origin: .zero, size: paneSize))
        grid.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.topAnchor.constraint(equalTo: view.topAnchor, constant: 26),
            grid.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            view.widthAnchor.constraint(equalToConstant: paneSize.width),
            view.heightAnchor.constraint(equalToConstant: paneSize.height),
        ])
        return view
    }

    static func makeCaption(_ text: String) -> NSTextField {
        let caption = NSTextField(wrappingLabelWithString: text)
        caption.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        caption.textColor = .secondaryLabelColor
        caption.isSelectable = false
        return caption
    }

    private static func makeLabel(_ text: String) -> NSTextField {
        NSTextField(labelWithString: text)
    }

    private static func makeStack(_ views: [NSView]) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        return stack
    }
}
