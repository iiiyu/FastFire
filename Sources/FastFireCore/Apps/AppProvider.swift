import Foundation

/// Finds apps by name; without a query, suggests the most used ones.
@MainActor
public final class AppProvider: ResultProvider {
    private typealias Ranked = (app: AppRecord, score: Int)

    private let index: AppIndex
    private let usage: UsageStore
    private let limit: Int

    public init(index: AppIndex, usage: UsageStore, limit: Int = 8) {
        self.index = index
        self.usage = usage
        self.limit = max(0, limit)
    }

    public func results(for query: String) -> [SearchResult] {
        let isBlank = query.allSatisfy(\.isWhitespace)
        let ranked = isBlank ? mostUsed() : matches(for: SearchText(query))
        return ranked.sorted(by: Self.precedes).prefix(limit).map { Self.result(for: $0.app) }
    }

    private func mostUsed() -> [Ranked] {
        index.apps.compactMap { app in
            let boost = usage.boost(for: app.url)
            return boost > 0 ? (app, boost) : nil
        }
    }

    private func matches(for query: SearchText) -> [Ranked] {
        index.apps.compactMap { app in
            app.score(for: query).map { (app, $0 + usage.boost(for: app.url)) }
        }
    }

    /// Falls back to the name and path, so that the order is stable between keystrokes.
    private static func precedes(_ first: Ranked, _ second: Ranked) -> Bool {
        if first.score != second.score { return first.score > second.score }
        return (first.app.name, first.app.url.path) < (second.app.name, second.app.url.path)
    }

    private static func result(for app: AppRecord) -> SearchResult {
        SearchResult(
            id: "app:\(app.url.path)",
            title: app.name,
            subtitle: AppLocation.description(of: app.url),
            icon: .file(iconURL(for: app.url)),
            action: .launchApp(app.url)
        )
    }

    /// The icon of a link, such as Safari in /Applications, would carry an alias badge.
    private static func iconURL(for app: URL) -> URL {
        let target = app.resolvingSymlinksInPath()
        return target.path == app.path ? app : target
    }
}
