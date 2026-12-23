import CoreGraphics

/// Where the user wants the launcher, relative to the screen so that it suits any display.
struct PanelPosition: Codable, Equatable {
    /// The panel's horizontal center, as a fraction of the screen's usable width.
    var centerFraction: CGFloat
    /// Gap above the panel, as a fraction of the screen's usable height.
    var topGapFraction: CGFloat

    static let `default` = PanelPosition(centerFraction: 0.5, topGapFraction: 0.2)
}

extension PanelPosition {
    init(topLeft: CGPoint, width: CGFloat, in visibleFrame: CGRect) {
        centerFraction = (topLeft.x + width / 2 - visibleFrame.minX) / visibleFrame.width
        topGapFraction = (visibleFrame.maxY - topLeft.y) / visibleFrame.height
    }
}

/// Positions the panel in AppKit's bottom-left based screen coordinates.
enum PanelPlacement {
    /// The top-left corner for a panel that may grow downwards to `maxSize`, kept on the screen.
    /// It doesn't depend on the current height, so the search field always appears in the same place.
    static func topLeft(
        for position: PanelPosition = .default, maxSize: CGSize, in visibleFrame: CGRect
    ) -> CGPoint {
        let left = visibleFrame.minX + visibleFrame.width * position.centerFraction - maxSize.width / 2
        let top = visibleFrame.maxY - visibleFrame.height * position.topGapFraction
        let rightmostLeft = visibleFrame.maxX - maxSize.width
        let lowestTop = visibleFrame.minY + maxSize.height
        return CGPoint(
            x: max(min(left, rightmostLeft), visibleFrame.minX).rounded(),
            y: min(max(top, lowestTop), visibleFrame.maxY).rounded()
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
