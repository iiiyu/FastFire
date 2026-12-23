import CoreGraphics

/// Positions the panel in AppKit's bottom-left based screen coordinates.
enum PanelPlacement {
    /// Gap above the panel, as a fraction of the screen's usable height.
    static let topGapFraction: CGFloat = 0.2

    /// The top-left corner for a panel that may grow downwards to `maxSize`.
    /// It only depends on the screen, so the search field always appears in the same place.
    static func topLeft(maxSize: CGSize, in visibleFrame: CGRect) -> CGPoint {
        let preferredTop = visibleFrame.maxY - visibleFrame.height * topGapFraction
        let lowestTop = visibleFrame.minY + maxSize.height
        return CGPoint(
            x: (visibleFrame.midX - maxSize.width / 2).rounded(),
            y: min(max(preferredTop, lowestTop), visibleFrame.maxY).rounded()
        )
    }

    static func frame(topLeft: CGPoint, size: CGSize) -> CGRect {
        CGRect(x: topLeft.x, y: topLeft.y - size.height, width: size.width, height: size.height)
    }

    /// Index of the screen containing `point`. Unlike `CGRect.contains`, this includes the top
    /// edge, where the pointer rests when it is pushed against the menu bar.
    static func screenIndex(containing point: CGPoint, in frames: [CGRect]) -> Int? {
        frames.firstIndex {
            point.x >= $0.minX && point.x < $0.maxX && point.y > $0.minY && point.y <= $0.maxY
        }
    }
}
