import AppKit
import Testing
@testable import FastFireUI

struct PanelSnapTests {
    private static let target = CGPoint(x: 360, y: 720)

    @Test(arguments: [
        // Near both guides, near one of them, exactly at the limit, and just beyond it.
        (CGPoint(x: 365, y: 712), target, true, true),
        (CGPoint(x: 350, y: 500), CGPoint(x: 360, y: 500), true, false),
        (CGPoint(x: 100, y: 725), CGPoint(x: 100, y: 720), false, true),
        (CGPoint(x: 374, y: 706), target, true, true),
        (CGPoint(x: 375, y: 705), CGPoint(x: 375, y: 705), false, false),
    ])
    func snapsEachAxis(topLeft: CGPoint, expected: CGPoint, isCentered: Bool, isAtDefaultHeight: Bool) {
        let snap = PanelSnap(topLeft: topLeft, target: Self.target)
        #expect(snap.topLeft == expected)
        #expect(snap.isCentered == isCentered)
        #expect(snap.isAtDefaultHeight == isAtDefaultHeight)
    }
}

@MainActor
struct PanelPositionPreferenceTests {
    @Test func persistsAndResets() throws {
        let suite = try TemporaryDefaults()
        let preference = PanelPositionPreference(defaults: suite.defaults)
        #expect(preference.isDefault)
        let position = PanelPosition(centerFraction: 0.25, topGapFraction: 0.1)
        preference.position = position
        #expect(PanelPositionPreference(defaults: suite.defaults).position == position)
        #expect(!preference.isDefault)
        preference.reset()
        #expect(preference.isDefault)
    }

    @Test func badDataFallsBackToTheDefault() throws {
        let suite = try TemporaryDefaults()
        suite.defaults.set(Data("{}".utf8), forKey: PanelPositionPreference.key)
        #expect(PanelPositionPreference(defaults: suite.defaults).isDefault)
    }
}

/// Moves a panel that never appears, on a made-up 1440 × 900 screen.
@MainActor
struct PanelDraggerTests {
    private let suite: TemporaryDefaults
    private let preference: PanelPositionPreference
    private let panel = NSPanel(
        contentRect: CGRect(x: 360, y: 660, width: 720, height: 60),
        styleMask: .borderless, backing: .buffered, defer: true
    )
    private let dragger: PanelDragger
    private let mouse = CGPoint(x: 700, y: 700)

    init() throws {
        suite = try TemporaryDefaults()
        preference = PanelPositionPreference(defaults: suite.defaults)
        let frame = CGRect(x: 0, y: 0, width: 1440, height: 900)
        dragger = PanelDragger(panel: panel, preference: preference) { point in
            frame.contains(point) ? .init(frame: frame, visibleFrame: frame) : nil
        }
    }

    private var topLeft: CGPoint { CGPoint(x: panel.frame.minX, y: panel.frame.maxY) }

    @Test func remembersWhereItWasDropped() {
        dragger.move(to: CGPoint(x: 144, y: 810), mouse: mouse)
        dragger.finish(mouse: mouse)
        #expect(topLeft == CGPoint(x: 144, y: 810))
        #expect(preference.position == PanelPosition(centerFraction: 0.35, topGapFraction: 0.1))
    }

    @Test func droppingOnTheGuidesRestoresTheDefault() {
        preference.position = PanelPosition(centerFraction: 0.3, topGapFraction: 0.1)
        dragger.move(to: CGPoint(x: 352, y: 731), mouse: mouse)
        #expect(topLeft == CGPoint(x: 360, y: 720))
        dragger.finish(mouse: mouse)
        #expect(preference.isDefault)
    }

    /// Results open below the search bar and need room there.
    @Test func movesBackOntoTheScreen() {
        dragger.move(to: CGPoint(x: -300, y: 100), mouse: mouse)
        #expect(topLeft == CGPoint(x: -300, y: 100))
        dragger.finish(mouse: mouse)
        #expect(topLeft == CGPoint(x: 0, y: LauncherLayout.maxHeight))
    }

    @Test func aClickChangesNothing() {
        dragger.finish(mouse: mouse)
        #expect(preference.isDefault)
        #expect(topLeft == CGPoint(x: 360, y: 720))
    }
}
