import Foundation

/// Decides which providers answer a query, and in which order.
@MainActor
public final class SearchCoordinator: Searching {
    public struct Providers {
        public var calculator: any ResultProvider
        public var apps: any ResultProvider
        public var commands: any ResultProvider
        public var webSearch: any ResultProvider
        public var clipboard: any ResultProvider
        public var dictionary: any ResultProvider

        public init(
            calculator: any ResultProvider,
            apps: any ResultProvider,
            commands: any ResultProvider,
            webSearch: any ResultProvider,
            clipboard: any ResultProvider,
            dictionary: any ResultProvider
        ) {
            self.calculator = calculator
            self.apps = apps
            self.commands = commands
            self.webSearch = webSearch
            self.clipboard = clipboard
            self.dictionary = dictionary
        }
    }

    private let providers: Providers

    public init(providers: Providers) {
        self.providers = providers
    }

    public func results(for query: String, in mode: LauncherMode) -> [SearchResult] {
        switch mode {
        case .root: rootResults(for: query)
        case .clipboard: providers.clipboard.results(for: query)
        case .dictionary: providers.dictionary.results(for: query)
        }
    }

    /// The web search comes last, so it is the default action exactly when nothing else matched.
    private func rootResults(for query: String) -> [SearchResult] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return definitionResults(for: query)
            + providers.calculator.results(for: query)
            + providers.apps.results(for: query)
            + providers.commands.results(for: query)
            + providers.webSearch.results(for: query)
    }

    /// Leaves out a failed lookup, because "def leppard" is more likely a web search.
    private func definitionResults(for query: String) -> [SearchResult] {
        guard let term = DictionaryProvider.inlineTerm(in: query) else { return [] }
        return providers.dictionary.results(for: term).filter { $0.detail != nil }
    }
}
