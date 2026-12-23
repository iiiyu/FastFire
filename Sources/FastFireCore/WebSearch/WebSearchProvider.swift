/// Offers to search the web for whatever was typed.
@MainActor
public final class WebSearchProvider: ResultProvider {
    public init() {}

    public func results(for query: String) -> [SearchResult] {
        guard let url = GoogleSearch.url(for: query) else { return [] }
        return [
            SearchResult(
                id: "web-search",
                title: "Search Google for “\(query.trimmed)”",
                subtitle: "Open in your default browser",
                icon: .symbol("magnifyingglass"),
                action: .openURL(url)
            )
        ]
    }
}
