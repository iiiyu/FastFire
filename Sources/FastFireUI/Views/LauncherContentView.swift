import AppKit
import FastFireCore

/// The panel's content: search bar, results, preview and footer on a translucent background.
final class LauncherContentView: NSVisualEffectView {
    let searchBar = SearchBarView()
    let list = ResultListView()
    let preview = PreviewView()
    let footer = FooterView()
    let emptyLabel = NSTextField.truncatingLabel(size: 15)
    private let separator = LineView()
    private let divider = LineView()

    private(set) var launcherLayout = LauncherLayout(mode: .root, resultCount: 0)

    init() {
        super.init(frame: NSRect(origin: .zero, size: launcherLayout.size))
        material = .popover
        blendingMode = .behindWindow
        // The app is never active, which would otherwise make the background opaque and dull.
        state = .active
        maskImage = Self.roundedMask(radius: LauncherLayout.Metrics.cornerRadius)
        emptyLabel.alignment = .center
        emptyLabel.textColor = .secondaryLabelColor
        for view in [searchBar, separator, list, divider, preview, emptyLabel, footer] {
            addSubview(view)
        }
        applyLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }

    /// Updates the parts affected by `change`.
    func render(_ viewModel: LauncherViewModel, change: LauncherViewModel.Change) {
        if change.contains(.mode) {
            searchBar.setMode(viewModel.mode)
        }
        if change.contains(.query) {
            searchBar.setQuery(viewModel.query)
        }
        if change.contains(.results) {
            launcherLayout = LauncherLayout(mode: viewModel.mode, resultCount: viewModel.results.count)
            applyLayout()
            emptyLabel.stringValue = viewModel.mode.emptyMessage(for: viewModel.query)
            list.setResults(viewModel.results)
        }
        renderSelection(of: viewModel)
    }

    /// Whether the launcher can be dragged from here: the footer and the search bar, except
    /// where a click would place the insertion point in typed text.
    func isDragHandle(_ point: CGPoint) -> Bool {
        if !footer.isHidden, footer.frame.contains(point) { return true }
        guard searchBar.frame.contains(point) else { return false }
        return searchBar.field.stringValue.isEmpty
            || !searchBar.field.bounds.contains(searchBar.field.convert(point, from: self))
    }

    private func renderSelection(of viewModel: LauncherViewModel) {
        list.setSelectedIndex(viewModel.selectedIndex)
        if launcherLayout.preview != nil {
            preview.setDetail(viewModel.selectedResult?.detail ?? "")
        }
        footer.setHints(
            leading: [.escape(mode: viewModel.mode, isQueryEmpty: viewModel.query.isEmpty)],
            trailing: KeyHint.actions(for: viewModel.selectedResult)
        )
    }

    private func applyLayout() {
        place(searchBar, at: launcherLayout.searchBar)
        place(separator, at: launcherLayout.separator)
        place(list, at: launcherLayout.list)
        place(divider, at: launcherLayout.divider)
        place(preview, at: launcherLayout.preview)
        place(emptyLabel, at: launcherLayout.emptyState.map(centeredLine))
        place(footer, at: launcherLayout.footer)
    }

    private func place(_ view: NSView, at frame: CGRect?) {
        view.isHidden = frame == nil
        if let frame { view.frame = frame }
    }

    /// The strip in the middle of `body` that fits the empty-state label.
    private func centeredLine(in body: CGRect) -> CGRect {
        let height = emptyLabel.intrinsicContentSize.height
        return body.insetBy(dx: 24, dy: ((body.height - height) / 2).rounded(.down))
    }

    /// A mask, unlike a layer's corner radius, also shapes the window's shadow.
    private static func roundedMask(radius: CGFloat) -> NSImage {
        let side = 2 * radius + 1
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
