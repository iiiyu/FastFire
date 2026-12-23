import AppKit
import FastFireCore

/// The scrolling list of results.
final class ResultListView: NSScrollView {
    var onSelect: ((Int) -> Void)?
    var onActivate: ((Int) -> Void)?

    let tableView: NSTableView = UnfocusableTableView()
    private let icons = IconProvider()
    private var results: [SearchResult] = []
    private var isUpdating = false

    init() {
        super.init(frame: .zero)
        configureTable()
        documentView = tableView
        drawsBackground = false
        hasVerticalScroller = true
        autohidesScrollers = true
        scrollerStyle = .overlay
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func setResults(_ results: [SearchResult]) {
        self.results = results
        updateTable { tableView.reloadData() }
    }

    func setSelectedIndex(_ index: Int?) {
        guard let index, index < tableView.numberOfRows else { return }
        updateTable {
            tableView.selectRowIndexes([index], byExtendingSelection: false)
            tableView.scrollRowToVisible(index)
        }
    }

    /// Runs changes whose selection notifications don't stem from the user.
    private func updateTable(_ changes: () -> Void) {
        isUpdating = true
        changes()
        isUpdating = false
    }

    private func configureTable() {
        let column = NSTableColumn(identifier: ResultCellView.reuseIdentifier)
        column.resizingMask = .autoresizingMask
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.style = .plain
        tableView.rowHeight = LauncherLayout.Metrics.rowHeight
        tableView.intercellSpacing = .zero
        tableView.backgroundColor = .clear
        tableView.allowsEmptySelection = false
        tableView.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        tableView.setAccessibilityLabel("Results")
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.doubleAction = #selector(rowDoubleClicked)
    }

    @objc private func rowDoubleClicked() {
        guard tableView.clickedRow >= 0 else { return }
        onActivate?(tableView.clickedRow)
    }
}

extension ResultListView: NSTableViewDataSource, NSTableViewDelegate {
    func numberOfRows(in tableView: NSTableView) -> Int {
        results.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let reused = tableView.makeView(withIdentifier: ResultCellView.reuseIdentifier, owner: nil)
        let cell = reused as? ResultCellView ?? ResultCellView()
        cell.configure(with: results[row], row: row, icon: icons.image(for: results[row].icon))
        return cell
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        ResultRowView()
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        guard !isUpdating, tableView.selectedRow >= 0 else { return }
        onSelect?(tableView.selectedRow)
    }
}

/// Clicking a row must not take the keyboard focus from the search field.
private final class UnfocusableTableView: NSTableView {
    override var acceptsFirstResponder: Bool { false }
}
