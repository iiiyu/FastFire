import CoreGraphics

/// Pulls a dragged panel onto the guides, which cross at its default position.
/// Each axis snaps on its own.
struct PanelSnap: Equatable {
    static let distance: CGFloat = 14

    let topLeft: CGPoint
    /// On the vertical guide, i.e. centered on the screen.
    let isCentered: Bool
    /// On the horizontal guide, i.e. at the default height.
    let isAtDefaultHeight: Bool

    init(topLeft: CGPoint, target: CGPoint) {
        isCentered = abs(topLeft.x - target.x) <= Self.distance
        isAtDefaultHeight = abs(topLeft.y - target.y) <= Self.distance
        self.topLeft = CGPoint(
            x: isCentered ? target.x : topLeft.x,
            y: isAtDefaultHeight ? target.y : topLeft.y
        )
    }
}
