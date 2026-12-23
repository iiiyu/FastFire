import FastFireCore
import Foundation

@MainActor
final class FakeSearcher: Searching {
    var results: [LauncherMode: [SearchResult]] = [:]
    private(set) var queries: [String] = []

    init(_ results: [LauncherMode: [SearchResult]] = [:]) {
        self.results = results
    }

    /// Returns the results whose title contains the query.
    func results(for query: String, in mode: LauncherMode) -> [SearchResult] {
        queries.append(query)
        return (results[mode] ?? []).filter { query.isEmpty || $0.title.contains(query) }
    }
}

@MainActor
final class FakePerformer: ActionPerforming {
    var outcome = ActionOutcome.dismiss
    var onPerform: ((ResultAction) -> Void)?
    private(set) var actions: [ResultAction] = []

    func perform(_ action: ResultAction) -> ActionOutcome {
        actions.append(action)
        onPerform?(action)
        return outcome
    }
}

extension SearchResult {
    static func fake(_ title: String, detail: String? = nil, deletable: Bool = false) -> SearchResult {
        SearchResult(
            id: title,
            title: title,
            icon: .symbol("doc"),
            detail: detail,
            action: .copyText(title),
            deleteAction: deletable ? .copyText("delete \(title)") : nil
        )
    }
}

extension [SearchResult] {
    static func fakes(_ titles: String..., deletable: Bool = false) -> [SearchResult] {
        titles.map { .fake($0, deletable: deletable) }
    }
}
