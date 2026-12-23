import CoreGraphics
import FastFireCore
import Testing
@testable import FastFireUI

struct LauncherLayoutTests {
    @Test func rootWithoutResultsIsJustTheSearchBar() {
        let layout = LauncherLayout(mode: .root, resultCount: 0)
        #expect(layout.size == CGSize(width: 720, height: 60))
        #expect(layout.list == nil)
        #expect(layout.footer == nil)
        #expect(layout.emptyState == nil)
    }

    @Test(arguments: [(1, 153), (3, 249), (8, 489), (9, 489), (500, 489)])
    func rootGrowsUpToEightRows(count: Int, height: CGFloat) {
        let layout = LauncherLayout(mode: .root, resultCount: count)
        #expect(layout.size.height == height)
        #expect(layout.list?.height == CGFloat(min(count, 8)) * 48)
        #expect(layout.list?.width == 720)
        #expect(layout.preview == nil)
    }

    @Test(arguments: [LauncherMode.clipboard, .dictionary], [0, 1, 50])
    func splitModesHaveAFixedHeight(mode: LauncherMode, count: Int) {
        let layout = LauncherLayout(mode: mode, resultCount: count)
        #expect(layout.size.height == LauncherLayout.maxHeight)
        #expect((layout.emptyState != nil) == (count == 0))
        #expect((layout.list != nil) == (count > 0))
        #expect((layout.preview != nil) == (count > 0))
    }

    @Test(arguments: [LauncherMode.clipboard, .dictionary])
    func listAndPreviewShareTheWidth(mode: LauncherMode) throws {
        let layout = LauncherLayout(mode: mode, resultCount: 3)
        let list = try #require(layout.list)
        let divider = try #require(layout.divider)
        let preview = try #require(layout.preview)
        #expect(list.maxX == divider.minX)
        #expect(divider.maxX == preview.minX)
        #expect(preview.maxX == layout.size.width)
        #expect(preview.width > list.width)
    }

    @Test func partsAreStacked() throws {
        let layout = LauncherLayout(mode: .root, resultCount: 2)
        let separator = try #require(layout.separator)
        let list = try #require(layout.list)
        let footer = try #require(layout.footer)
        #expect(separator.minY == layout.searchBar.maxY)
        #expect(list.minY == separator.maxY + 6)
        #expect(footer.minY == list.maxY + 6)
    }
}

struct PanelPlacementTests {
    private let maxSize = CGSize(width: 720, height: 489)

    @Test(arguments: [
        // A regular screen: a fifth down from the top.
        (CGRect(x: 0, y: 0, width: 1440, height: 900), CGPoint(x: 360, y: 720)),
        // A second screen, left of and below the main one.
        (CGRect(x: -1920, y: -1080, width: 1920, height: 1000), CGPoint(x: -1320, y: -280)),
        // Too short for the gap: moves up so that the full height fits.
        (CGRect(x: 0, y: 0, width: 800, height: 520), CGPoint(x: 40, y: 489)),
        // Too short altogether: the search field stays on screen.
        (CGRect(x: 0, y: 0, width: 800, height: 400), CGPoint(x: 40, y: 400)),
    ])
    func topLeft(visibleFrame: CGRect, expected: CGPoint) {
        #expect(PanelPlacement.topLeft(maxSize: maxSize, in: visibleFrame) == expected)
    }

    @Test(arguments: [
        (0.25, 0.1, CGPoint(x: 0, y: 810)),
        (0.6, 0.3, CGPoint(x: 504, y: 630)),
        // Off the right and bottom edges.
        (1.5, 2, CGPoint(x: 720, y: 489)),
    ] as [(CGFloat, CGFloat, CGPoint)])
    func chosenPosition(center: CGFloat, topGap: CGFloat, expected: CGPoint) {
        let position = PanelPosition(centerFraction: center, topGapFraction: topGap)
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        #expect(PanelPlacement.topLeft(for: position, maxSize: maxSize, in: screen) == expected)
    }

    @Test(arguments: [60, 153, 489] as [CGFloat])
    func topEdgeIsStable(height: CGFloat) {
        let size = CGSize(width: 720, height: height)
        let frame = PanelPlacement.frame(topLeft: CGPoint(x: 10, y: 700), size: size)
        #expect(frame.maxY == 700)
        #expect(frame.minX == 10)
        #expect(frame.size == size)
    }

    @Test(arguments: [
        (CGPoint(x: 5, y: 5), 0),
        (CGPoint(x: 5, y: 100), 0),
        (CGPoint(x: 100, y: 50), 1),
        (CGPoint(x: 300, y: 50), nil),
    ] as [(CGPoint, Int?)])
    func screenLookup(point: CGPoint, expected: Int?) {
        let frames = [
            CGRect(x: 0, y: 0, width: 100, height: 100),
            CGRect(x: 100, y: 0, width: 100, height: 100),
        ]
        #expect(PanelPlacement.screenIndex(containing: point, in: frames) == expected)
    }
}
