import FastFireCore
import Testing
@testable import FastFireUI

@MainActor
struct LauncherViewModelTests {
    private let searcher = FakeSearcher([
        .root: .fakes("alpha", "beta", "gamma"),
        .clipboard: .fakes("one", "two", "three", deletable: true),
    ])
    private let performer = FakePerformer()
    private let model: LauncherViewModel

    init() {
        model = LauncherViewModel(searcher: searcher, performer: performer)
        model.enter(.root)
    }

    /// Makes the performer delete from the clipboard, as the real one does.
    private func deleteForReal() {
        performer.outcome = .refresh
        performer.onPerform = { [searcher] action in
            searcher.results[.clipboard]?.removeAll { $0.deleteAction == action }
        }
    }

    @Test func enteringAModeStartsFresh() {
        model.setQuery("a")
        model.moveSelection(by: 1)
        model.enter(.clipboard)
        #expect(model.mode == .clipboard)
        #expect(model.query.isEmpty)
        #expect(model.results.map(\.id) == ["one", "two", "three"])
        #expect(model.selectedIndex == 0)
    }

    @Test func queryFiltersAndResetsTheSelection() {
        model.moveSelection(by: 2)
        model.setQuery("a")
        #expect(model.selectedIndex == 0)
        model.setQuery("bet")
        #expect(model.selectedResult?.id == "beta")
        model.setQuery("nothing")
        #expect(model.results.isEmpty)
        #expect(model.selectedIndex == nil)
        #expect(model.selectedResult == nil)
    }

    @Test func unchangedQueryIsIgnored() {
        model.setQuery("a")
        let count = searcher.queries.count
        var changes = 0
        model.onChange = { _ in changes += 1 }
        model.setQuery("a")
        #expect(searcher.queries.count == count)
        #expect(changes == 0)
    }

    @Test(arguments: [(1, 1), (2, 2), (3, 0), (-1, 2), (-4, 2), (7, 1)])
    func selectionWraps(offset: Int, expected: Int) {
        model.moveSelection(by: offset)
        #expect(model.selectedIndex == expected)
    }

    @Test func movingWithoutResultsDoesNothing() {
        model.setQuery("nothing")
        model.moveSelection(by: 1)
        #expect(model.selectedIndex == nil)
    }

    @Test(arguments: [-1, 3, 100])
    func outOfRangeRowsAreIgnored(index: Int) {
        model.select(index)
        model.activate(at: index)
        #expect(model.selectedIndex == 0)
        #expect(performer.actions.isEmpty)
    }

    // MARK: Refresh

    @Test func refreshKeepsTheSelectionByID() {
        model.select(1)
        searcher.results[.root] = .fakes("new", "alpha", "beta")
        model.refresh()
        #expect(model.selectedResult?.id == "beta")
        #expect(model.selectedIndex == 2)
    }

    @Test func refreshSelectsTheFirstRowIfThereWasNone() {
        searcher.results[.root] = []
        model.refresh()
        #expect(model.selectedIndex == nil)
        searcher.results[.root] = .fakes("x", "y")
        model.refresh()
        #expect(model.selectedIndex == 0)
    }

    // MARK: Activation

    @Test func activationPerformsTheActionAndDismisses() {
        var dismissals = 0
        model.onDismiss = { dismissals += 1 }
        model.activate(at: 2)
        #expect(performer.actions == [.copyText("gamma")])
        #expect(dismissals == 1)
    }

    @Test func activationWithoutResultsDoesNothing() {
        model.setQuery("nothing")
        model.activateSelected()
        #expect(performer.actions.isEmpty)
    }

    @Test func outcomeCanChangeTheMode() {
        performer.outcome = .changeMode(.clipboard)
        model.setQuery("alp")
        model.activateSelected()
        #expect(model.mode == .clipboard)
        #expect(model.query.isEmpty)
    }

    @Test func outcomeCanRefresh() {
        performer.outcome = .refresh
        var dismissed = false
        model.onDismiss = { dismissed = true }
        model.setQuery("a")
        model.activateSelected()
        #expect(searcher.queries.suffix(2) == ["a", "a"])
        #expect(!dismissed)
    }

    // MARK: Deletion

    @Test(arguments: [(0, "two"), (1, "three"), (2, "two")])
    func deletionSelectsANeighbour(index: Int, neighbour: String) {
        deleteForReal()
        model.enter(.clipboard)
        model.select(index)
        model.deleteSelected()
        #expect(model.results.count == 2)
        #expect(model.selectedResult?.id == neighbour)
    }

    /// The store may report its change, and so trigger a reload, before `perform` returns.
    @Test func deletionToleratesAReloadWhilePerforming() {
        deleteForReal()
        let delete = performer.onPerform
        performer.onPerform = { [model] action in
            delete?(action)
            model.refresh()
        }
        model.enter(.clipboard)
        model.select(1)
        model.deleteSelected()
        #expect(model.selectedResult?.id == "three")
    }

    @Test func everythingCanBeDeleted() {
        deleteForReal()
        model.enter(.clipboard)
        for _ in 0..<4 { model.deleteSelected() }
        #expect(model.results.isEmpty)
        #expect(model.selectedIndex == nil)
        #expect(performer.actions.count == 3)
    }

    @Test func undeletableResultsStay() {
        #expect(!model.canDeleteSelected)
        model.deleteSelected()
        #expect(performer.actions.isEmpty)
    }

    // MARK: Stepping back

    @Test(arguments: [LauncherMode.clipboard, .dictionary])
    func cancelStepsBackOneLevelAtATime(mode: LauncherMode) {
        var dismissals = 0
        model.onDismiss = { dismissals += 1 }
        model.enter(mode)
        model.setQuery("t")

        model.cancel()
        #expect(model.mode == mode)
        #expect(model.query.isEmpty)
        model.cancel()
        #expect(model.mode == .root)
        #expect(dismissals == 0)

        model.setQuery("a")
        model.cancel()
        #expect(model.query.isEmpty)
        #expect(dismissals == 0)
        model.cancel()
        #expect(dismissals == 1)
    }

    @Test func leavingRootDoesNothing() {
        let count = searcher.queries.count
        model.leaveMode()
        #expect(searcher.queries.count == count)
    }

    // MARK: Commands and callbacks

    @Test func commandsAreDispatched() {
        deleteForReal()
        model.enter(.clipboard)
        model.perform(.moveDown)
        #expect(model.selectedIndex == 1)
        model.perform(.moveUp)
        #expect(model.selectedIndex == 0)
        model.perform(.deleteSelected)
        model.perform(.activateSelected)
        model.perform(.activateRow(1))
        #expect(performer.actions == [.copyText("delete one"), .copyText("two"), .copyText("three")])
        model.setQuery("t")
        model.perform(.cancel)
        #expect(model.query.isEmpty)
        model.perform(.leaveMode)
        #expect(model.mode == .root)
    }

    @Test func changesNameWhatWasTouched() {
        var changes: [LauncherViewModel.Change] = []
        model.onChange = { changes.append($0) }
        model.setQuery("a")
        model.moveSelection(by: 1)
        model.select(1)
        model.refresh()
        model.enter(.clipboard)
        #expect(changes == [
            [.query, .results, .selection], .selection, [.results, .selection], .all,
        ])
    }
}
