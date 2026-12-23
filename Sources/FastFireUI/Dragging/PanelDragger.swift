import AppKit

/// Moves the launcher with the mouse, shows the guides and remembers the new position.
@MainActor
final class PanelDragger {
    struct Screen: Equatable {
        let frame: CGRect
        let visibleFrame: CGRect
    }

    /// Movement below this is a click.
    static let minimumDistance: CGFloat = 3
    private static let maxSize = CGSize(width: LauncherLayout.Metrics.width, height: LauncherLayout.maxHeight)

    private let panel: NSPanel
    private let preference: PanelPositionPreference
    private let screenAt: (CGPoint) -> Screen?
    private lazy var guideWindow = GuideWindow()
    private var snap: PanelSnap?

    init(panel: NSPanel, preference: PanelPositionPreference, screenAt: @escaping (CGPoint) -> Screen?) {
        self.panel = panel
        self.preference = preference
        self.screenAt = screenAt
    }

    /// Follows the mouse until its button is released.
    func track() {
        let start = NSEvent.mouseLocation
        let origin = topLeft(of: panel.frame)
        var isDragging = false
        panel.trackEvents(
            matching: [.leftMouseDragged, .leftMouseUp], timeout: NSEvent.foreverDuration, mode: .eventTracking
        ) { [weak self] event, stop in
            guard let self, let event, event.type == .leftMouseDragged else {
                stop.pointee = true
                return
            }
            let mouse = NSEvent.mouseLocation
            let offset = CGVector(dx: mouse.x - start.x, dy: mouse.y - start.y)
            isDragging = isDragging || hypot(offset.dx, offset.dy) >= Self.minimumDistance
            if isDragging {
                move(to: CGPoint(x: origin.x + offset.dx, y: origin.y + offset.dy), mouse: mouse)
            }
        }
        if isDragging { finish(mouse: NSEvent.mouseLocation) }
    }

    /// Moves the panel's top-left corner to `proposed`, or onto a guide nearby.
    func move(to proposed: CGPoint, mouse: CGPoint) {
        guard let screen = screenAt(mouse) else { return }
        let target = PanelPlacement.topLeft(maxSize: Self.maxSize, in: screen.visibleFrame)
        let snap = PanelSnap(topLeft: proposed, target: target)
        panel.setFrameTopLeftPoint(snap.topLeft)
        giveFeedback(for: snap)
        self.snap = snap
        guard panel.isVisible else { return }
        let crossing = CGPoint(x: target.x + Self.maxSize.width / 2, y: target.y)
        guideWindow.show(crossing: crossing, snap: snap, on: screen.frame, below: panel)
    }

    /// Stores the position and moves the panel back if it could grow off the screen.
    func finish(mouse: CGPoint) {
        guideWindow.orderOut(nil)
        defer { snap = nil }
        guard let snap, let screen = screenAt(mouse) else { return }
        var position = PanelPosition(topLeft: snap.topLeft, width: Self.maxSize.width, in: screen.visibleFrame)
        // Exactly, so that it is centered on displays of another size, too.
        if snap.isCentered { position.centerFraction = PanelPosition.default.centerFraction }
        if snap.isAtDefaultHeight { position.topGapFraction = PanelPosition.default.topGapFraction }
        preference.position = position
        panel.setFrameTopLeftPoint(
            PanelPlacement.topLeft(for: position, maxSize: Self.maxSize, in: screen.visibleFrame)
        )
    }

    private func giveFeedback(for newSnap: PanelSnap) {
        let isNewlySnapped = newSnap.isCentered && snap?.isCentered == false
            || newSnap.isAtDefaultHeight && snap?.isAtDefaultHeight == false
        if isNewlySnapped {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
    }

    private func topLeft(of frame: CGRect) -> CGPoint {
        CGPoint(x: frame.minX, y: frame.maxY)
    }
}
