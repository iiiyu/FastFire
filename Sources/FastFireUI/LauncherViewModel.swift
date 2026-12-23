import FastFireCore

/// The launcher's state and behaviour, independent of any view.
@MainActor
final class LauncherViewModel {
    /// The parts of the state that a mutation touched.
    struct Change: OptionSet, Sendable {
        let rawValue: Int

        static let query = Change(rawValue: 1 << 0)
        static let mode = Change(rawValue: 1 << 1)
        static let results = Change(rawValue: 1 << 2)
        static let selection = Change(rawValue: 1 << 3)
        static let all: Change = [.query, .mode, .results, .selection]
    }

    private(set) var query = ""
    private(set) var mode = LauncherMode.root
    private(set) var results: [SearchResult] = []
    /// Always a valid index into `results`, or nil if there are none.
    private(set) var selectedIndex: Int?

    var onChange: ((Change) -> Void)?
    var onDismiss: (() -> Void)?

    private let searcher: any Searching
    private let performer: any ActionPerforming

    init(searcher: any Searching, performer: any ActionPerforming) {
        self.searcher = searcher
        self.performer = performer
    }

    var selectedResult: SearchResult? {
        selectedIndex.map { results[$0] }
    }

    var canDeleteSelected: Bool {
        selectedResult?.deleteAction != nil
    }

    // MARK: Query and mode

    /// Switches to `mode` with an empty query, even if it is already the current one.
    func enter(_ mode: LauncherMode) {
        self.mode = mode
        query = ""
        search()
        onChange?(.all)
    }

    func setQuery(_ newQuery: String) {
        guard newQuery != query else { return }
        query = newQuery
        search()
        onChange?([.query, .results, .selection])
    }

    /// Queries again after the data changed. If the selected result is gone, its successor
    /// takes over, which is also what makes deleting several rows in a row work.
    func refresh() {
        let previousID = selectedResult?.id
        let previousIndex = selectedIndex ?? 0
        results = searcher.results(for: query, in: mode)
        selectedIndex = results.firstIndex { $0.id == previousID }
            ?? (results.isEmpty ? nil : min(previousIndex, results.count - 1))
        onChange?([.results, .selection])
    }

    private func search() {
        results = searcher.results(for: query, in: mode)
        selectedIndex = results.isEmpty ? nil : 0
    }

    // MARK: Selection

    func select(_ index: Int) {
        guard results.indices.contains(index), index != selectedIndex else { return }
        selectedIndex = index
        onChange?(.selection)
    }

    /// Moves the selection, wrapping around at both ends.
    func moveSelection(by offset: Int) {
        guard let selectedIndex else { return }
        let count = results.count
        select(((selectedIndex + offset) % count + count) % count)
    }

    // MARK: Actions

    func perform(_ command: LauncherCommand) {
        switch command {
        case .moveUp: moveSelection(by: -1)
        case .moveDown: moveSelection(by: 1)
        case .activateSelected: activateSelected()
        case .activateRow(let index): activate(at: index)
        case .deleteSelected: deleteSelected()
        case .cancel: cancel()
        case .leaveMode: leaveMode()
        }
    }

    func activateSelected() {
        guard let selectedResult else { return }
        handle(performer.perform(selectedResult.action))
    }

    func activate(at index: Int) {
        guard results.indices.contains(index) else { return }
        select(index)
        activateSelected()
    }

    func deleteSelected() {
        guard let action = selectedResult?.deleteAction else { return }
        handle(performer.perform(action))
    }

    /// Steps back once: clears the query, else leaves the mode, else dismisses the launcher.
    func cancel() {
        if !query.isEmpty {
            setQuery("")
        } else if mode != .root {
            leaveMode()
        } else {
            onDismiss?()
        }
    }

    func leaveMode() {
        guard mode != .root else { return }
        enter(.root)
    }

    private func handle(_ outcome: ActionOutcome) {
        switch outcome {
        case .dismiss: onDismiss?()
        case .refresh: refresh()
        case .changeMode(let mode): enter(mode)
        }
    }
}
