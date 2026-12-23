import Foundation

/// Shows the definition of the typed word.
@MainActor
public final class DictionaryProvider: ResultProvider {
    private static let inlineKeywords: Set<String> = ["define", "dict", "def", "词典", "查词", "字典"]

    private let dictionary: any DictionaryLookingUp

    public init(dictionary: any DictionaryLookingUp = SystemDictionary()) {
        self.dictionary = dictionary
    }

    /// The term to look up when a root-mode query asks for a definition, as in "define apple".
    public static func inlineTerm(in query: String) -> String? {
        let parts = query.trimmed.split(maxSplits: 1, whereSeparator: \.isWhitespace)
        guard parts.count == 2, inlineKeywords.contains(parts[0].lowercased()) else { return nil }
        return String(parts[1]).trimmed
    }

    public func results(for query: String) -> [SearchResult] {
        let term = query.trimmed
        guard !term.isEmpty, let url = Self.dictionaryAppURL(for: term) else { return [] }
        guard let definition = dictionary.definition(of: term), !definition.trimmed.isEmpty else {
            return [notFoundResult(for: term, url: url)]
        }
        return [foundResult(for: term, definition: definition, url: url)]
    }

    static func dictionaryAppURL(for term: String) -> URL? {
        term.strictlyPercentEncoded.flatMap { URL(string: "dict://\($0)") }
    }

    private func foundResult(for term: String, definition: String, url: URL) -> SearchResult {
        SearchResult(
            id: "dictionary",
            title: term,
            subtitle: DefinitionFormatter.summary(of: definition),
            icon: .symbol("character.book.closed"),
            detail: DefinitionFormatter.format(definition),
            action: .openURL(url)
        )
    }

    private func notFoundResult(for term: String, url: URL) -> SearchResult {
        SearchResult(
            id: "dictionary:none",
            title: "No definition found for “\(term)”",
            subtitle: "Open in Dictionary",
            icon: .symbol("character.book.closed"),
            action: .openURL(url)
        )
    }
}
