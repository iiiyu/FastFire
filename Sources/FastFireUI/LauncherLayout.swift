import CoreGraphics
import FastFireCore

/// Frames of the panel's parts, in top-left based coordinates. A nil frame means hidden.
struct LauncherLayout: Equatable {
    enum Metrics {
        static let width: CGFloat = 720
        static let searchBarHeight: CGFloat = 60
        static let rowHeight: CGFloat = 48
        static let maxVisibleRows = 8
        static let listPadding: CGFloat = 6
        static let footerHeight: CGFloat = 32
        static let lineWidth: CGFloat = 1
        static let cornerRadius: CGFloat = 14
    }

    let searchBar: CGRect
    private(set) var separator: CGRect?
    private(set) var list: CGRect?
    private(set) var divider: CGRect?
    private(set) var preview: CGRect?
    private(set) var emptyState: CGRect?
    private(set) var footer: CGRect?

    init(mode: LauncherMode, resultCount: Int) {
        searchBar = CGRect(x: 0, y: 0, width: Metrics.width, height: Metrics.searchBarHeight)
        if mode == .root {
            guard resultCount > 0 else { return }
            let body = addBody(rows: min(resultCount, Metrics.maxVisibleRows))
            list = body.insetBy(dx: 0, dy: Metrics.listPadding)
        } else {
            let body = addBody(rows: Metrics.maxVisibleRows)
            if resultCount > 0 {
                split(body, listWidth: Self.listWidth(in: mode))
            } else {
                emptyState = body
            }
        }
    }

    var size: CGSize {
        CGSize(width: Metrics.width, height: footer?.maxY ?? searchBar.maxY)
    }

    /// The tallest the panel can get.
    static let maxHeight = LauncherLayout(mode: .root, resultCount: Metrics.maxVisibleRows).size.height

    private static func listWidth(in mode: LauncherMode) -> CGFloat {
        mode == .dictionary ? 220 : 300
    }

    /// Adds the separator and the footer, and returns the space between them.
    private mutating func addBody(rows: Int) -> CGRect {
        let line = CGRect(x: 0, y: searchBar.maxY, width: Metrics.width, height: Metrics.lineWidth)
        let body = CGRect(
            x: 0,
            y: line.maxY,
            width: Metrics.width,
            height: CGFloat(rows) * Metrics.rowHeight + 2 * Metrics.listPadding
        )
        separator = line
        footer = CGRect(x: 0, y: body.maxY, width: Metrics.width, height: Metrics.footerHeight)
        return body
    }

    private mutating func split(_ body: CGRect, listWidth: CGFloat) {
        let (left, rest) = body.divided(atDistance: listWidth, from: .minXEdge)
        let (line, right) = rest.divided(atDistance: Metrics.lineWidth, from: .minXEdge)
        list = left.insetBy(dx: 0, dy: Metrics.listPadding)
        divider = line
        preview = right
    }
}
