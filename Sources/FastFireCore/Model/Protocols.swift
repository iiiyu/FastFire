/// Produces results for one feature. Called on every keystroke, so it must be fast.
@MainActor
public protocol ResultProvider {
    func results(for query: String) -> [SearchResult]
}

/// Combines the providers into the list for a mode.
@MainActor
public protocol Searching: AnyObject {
    func results(for query: String, in mode: LauncherMode) -> [SearchResult]
}

@MainActor
public protocol ActionPerforming: AnyObject {
    func perform(_ action: ResultAction) -> ActionOutcome
}
