import AppKit
import FastFireCore
import Testing
@testable import FastFireUI

/// Exercises the real views in a panel that never appears on screen.
@MainActor
struct LauncherPanelControllerTests {
    private let searcher = FakeSearcher([
        .root: .fakes("alpha", "beta", "gamma"),
        .clipboard: [
            .fake("one", detail: "First detail", deletable: true),
            .fake("two", detail: "Second detail", deletable: true),
        ],
    ])
    private let performer = FakePerformer()
    private let suite: TemporaryDefaults
    private let controller: LauncherPanelController
    private var content: LauncherContentView { controller.contentView }
    private var model: LauncherViewModel { controller.viewModel }

    init() throws {
        suite = try TemporaryDefaults()
        controller = LauncherPanelController(
            searcher: searcher,
            performer: performer,
            position: PanelPositionPreference(defaults: suite.defaults)
        )
        model.enter(.root)
        content.searchBar.focus()
    }

    private func editor() throws -> NSTextView {
        try #require(content.searchBar.field.currentEditor() as? NSTextView)
    }

    private func press(_ characters: String, keyCode: UInt16 = 0) throws -> Bool {
        let event = try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
            windowNumber: controller.panel.windowNumber, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: keyCode
        ))
        return controller.panel.performKeyEquivalent(with: event)
    }

    private func type(_ text: String) throws {
        try editor().insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0))
    }

    // MARK: Panel

    @Test func panelTakesKeysWithoutActivatingTheApp() {
        let panel = controller.panel
        #expect(panel.canBecomeKey)
        #expect(!panel.canBecomeMain)
        #expect(panel.styleMask.contains(.nonactivatingPanel))
        #expect(panel.level == .floating)
        #expect(!panel.hidesOnDeactivate)
        #expect(panel.collectionBehavior.isSuperset(of: [.canJoinAllSpaces, .fullScreenAuxiliary]))
        #expect(!controller.isVisible)
    }

    @Test func reloadingWhileHiddenDoesNotQuery() {
        let count = searcher.queries.count
        controller.reload()
        #expect(searcher.queries.count == count)
    }

    @Test func hiddenPanelReportsNoVisibilityChanges() async {
        var calls = 0
        controller.onShow = { calls += 1 }
        controller.onHide = { calls += 1 }
        controller.windowDidBecomeKey(Notification(name: NSWindow.didBecomeKeyNotification))
        controller.hide()
        await withCheckedContinuation { done in DispatchQueue.main.async { done.resume() } }
        #expect(calls == 0)
    }

    @Test func panelResizesBelowAFixedTopEdge() throws {
        let top = controller.panel.frame.maxY
        #expect(controller.panel.frame.height == 249)
        try type("bet")
        #expect(controller.panel.frame.height == 153)
        #expect(controller.panel.frame.maxY == top)
        try type("nothing")
        #expect(controller.panel.frame.height == 60)
        #expect(controller.panel.frame.maxY == top)
    }

    @Test func dragsByTheSearchBarAndFooter() throws {
        let inField = CGPoint(x: 300, y: 30)
        let magnifier = CGPoint(x: 25, y: 30)
        let footer = CGPoint(x: 300, y: content.bounds.maxY - 5)
        content.layoutSubtreeIfNeeded()
        #expect([inField, magnifier, footer].allSatisfy(content.isDragHandle))
        #expect(!content.isDragHandle(CGPoint(x: 300, y: 100)))
        // Clicks in typed text place the insertion point.
        try type("bet")
        #expect(!content.isDragHandle(inField))
        #expect(content.isDragHandle(magnifier))
    }

    // MARK: Search field

    @Test func typingSearches() throws {
        try type("bet")
        #expect(model.query == "bet")
        #expect(content.list.tableView.numberOfRows == 1)
    }

    @Test func navigationKeysReachTheViewModel() throws {
        try editor().doCommand(by: #selector(NSResponder.moveDown(_:)))
        #expect(model.selectedIndex == 1)
        #expect(content.list.tableView.selectedRow == 1)
        try editor().doCommand(by: #selector(NSResponder.insertNewline(_:)))
        #expect(performer.actions == [.copyText("beta")])
    }

    @Test func escapeClearsTheField() throws {
        try type("bet")
        try editor().doCommand(by: #selector(NSResponder.cancelOperation(_:)))
        #expect(content.searchBar.field.stringValue.isEmpty)
        #expect(model.results.count == 3)
    }

    @Test func compositionIsNotInterrupted() throws {
        let unspecified = NSRange(location: NSNotFound, length: 0)
        try editor().setMarkedText("a", selectedRange: NSRange(location: 1, length: 0), replacementRange: unspecified)
        #expect(controller.panel.isComposingText)
        for selector in [#selector(NSResponder.moveDown(_:)), #selector(NSResponder.insertNewline(_:))] {
            let isIntercepted = try controller.control(
                content.searchBar.field, textView: editor(), doCommandBy: selector
            )
            #expect(!isIntercepted)
        }
        _ = try press("2")
        #expect(performer.actions.isEmpty)
        #expect(model.selectedIndex == 0)
        #expect(try editor().hasMarkedText())
    }

    @Test func editShortcutsWorkWithoutAMenu() throws {
        try type("bet")
        #expect(try press("a"))
        #expect(try editor().selectedRange == NSRange(location: 0, length: 3))
        #expect(try press("z"))
        #expect(model.query.isEmpty)
    }

    @Test func otherShortcutsPassThrough() throws {
        #expect(try !press(","))
        #expect(try !press("\u{7F}"))
    }

    @Test func commandDigitActivates() throws {
        #expect(try press("3"))
        #expect(performer.actions == [.copyText("gamma")])
    }

    // MARK: Modes

    @Test func clipboardShowsThePreview() throws {
        model.enter(.clipboard)
        #expect(!content.preview.isHidden)
        #expect(content.emptyLabel.isHidden)
        #expect(content.preview.textView.string == "First detail")
        content.list.onSelect?(1)
        #expect(content.preview.textView.string == "Second detail")
        #expect(try press("\u{7F}"))
        #expect(performer.actions == [.copyText("delete two")])
    }

    @Test func searchFieldTakesOverWhenTheFocusedPreviewDisappears() {
        model.enter(.clipboard)
        controller.panel.makeFirstResponder(content.preview.textView)
        model.setQuery("nothing")
        #expect(content.preview.isHidden)
        #expect(content.searchBar.field.currentEditor() != nil)
    }

    /// Stops short of pasting, which would read the user's pasteboard.
    @Test func previewHandsPastingOver() throws {
        var pastes = 0
        content.preview.textView.onPaste = { pastes += 1 }
        model.enter(.clipboard)
        controller.panel.makeFirstResponder(content.preview.textView)
        #expect(try press("v"))
        #expect(pastes == 1)
    }

    @Test func emptyDictionaryShowsALabel() {
        model.enter(.dictionary)
        #expect(!content.emptyLabel.isHidden)
        #expect(content.emptyLabel.stringValue == LauncherMode.dictionary.emptyMessage(for: ""))
        #expect(content.preview.isHidden)
        #expect(content.list.isHidden)
    }

    @Test func rowsAreAccessible() throws {
        let cell = try #require(
            content.list.tableView.view(atColumn: 0, row: 0, makeIfNecessary: true) as? ResultCellView
        )
        #expect(cell.accessibilityLabel() == "alpha")
    }

    @Test(arguments: [(0, "⌘1"), (8, "⌘9"), (9, nil)] as [(Int, String?)])
    func rowHints(row: Int, expected: String?) {
        #expect(ResultCellView.hint(forRow: row) == expected)
    }

    @Test func iconsFallBackAndAreCached() {
        let icons = IconProvider()
        #expect(icons.image(for: .symbol("no.such.symbol")) != nil)
        let finder = ResultIcon.file(URL(filePath: "/System/Library/CoreServices/Finder.app"))
        #expect(icons.image(for: finder) === icons.image(for: finder))
    }
}
