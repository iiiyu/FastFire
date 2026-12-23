import AppKit

/// Shows the guides across the whole screen, below the launcher, while it is dragged.
final class GuideWindow: NSPanel {
    let guides = GuideView()

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        contentView = guides
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    }

    override var canBecomeKey: Bool { false }

    /// - Parameter crossing: Where the guides cross, in screen coordinates.
    func show(crossing: CGPoint, snap: PanelSnap, on screenFrame: CGRect, below panel: NSWindow) {
        if frame != screenFrame { setFrame(screenFrame, display: false) }
        guides.crossing = CGPoint(x: crossing.x - screenFrame.minX, y: crossing.y - screenFrame.minY)
        guides.isVerticalActive = snap.isCentered
        guides.isHorizontalActive = snap.isAtDefaultHeight
        if !isVisible {
            level = panel.level
            order(.below, relativeTo: panel.windowNumber)
        }
    }
}

/// A vertical and a horizontal line. A line the panel has snapped to is highlighted.
final class GuideView: NSView {
    var crossing = CGPoint.zero { didSet { redraw(ifChanged: oldValue != crossing) } }
    var isVerticalActive = false { didSet { redraw(ifChanged: oldValue != isVerticalActive) } }
    var isHorizontalActive = false { didSet { redraw(ifChanged: oldValue != isHorizontalActive) } }

    override func draw(_ dirtyRect: NSRect) {
        drawLine(
            from: CGPoint(x: crossing.x, y: bounds.minY), to: CGPoint(x: crossing.x, y: bounds.maxY),
            isActive: isVerticalActive
        )
        drawLine(
            from: CGPoint(x: bounds.minX, y: crossing.y), to: CGPoint(x: bounds.maxX, y: crossing.y),
            isActive: isHorizontalActive
        )
    }

    private func drawLine(from start: CGPoint, to end: CGPoint, isActive: Bool) {
        let line = NSBezierPath()
        line.move(to: start)
        line.line(to: end)
        // The dark edge keeps the line visible on a light background.
        line.lineWidth = isActive ? 4 : 3
        NSColor.black.withAlphaComponent(0.15).setStroke()
        line.stroke()
        line.lineWidth = isActive ? 2 : 1
        if !isActive { line.setLineDash([6, 5], count: 2, phase: 0) }
        (isActive ? NSColor.controlAccentColor : NSColor.white.withAlphaComponent(0.7)).setStroke()
        line.stroke()
    }

    private func redraw(ifChanged isChanged: Bool) {
        if isChanged { needsDisplay = true }
    }
}
