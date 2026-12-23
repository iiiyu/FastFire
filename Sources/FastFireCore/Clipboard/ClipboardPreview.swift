import Foundation

/// How an item's content is displayed and searched. Lengths are bounded, since text can be large.
struct ClipboardPreview {
    static let maxTitleLength = 200
    static let maxDetailLength = 20_000
    private static let maxLinkLength = 2_000

    let title: String
    let detail: String
    let icon: ResultIcon
    private let searchText: String

    init(_ content: ClipboardItem.Content) {
        switch content {
        case .text(let text):
            title = Self.singleLine(text)
            detail = Self.truncate(text, to: Self.maxDetailLength)
            icon = .symbol(Self.isLink(text) ? "link" : "doc.text")
        case .files(let urls):
            title = Self.fileTitle(urls)
            detail = Self.truncate(
                urls.map { $0.path(percentEncoded: false) }.joined(separator: "\n"),
                to: Self.maxDetailLength
            )
            icon = urls.first.map(ResultIcon.file) ?? .symbol("doc")
        }
        searchText = Self.fold(detail)
    }

    /// - Parameter terms: Search terms as returned by `searchTerms(in:)`.
    func matches(_ terms: [String]) -> Bool {
        terms.allSatisfy { searchText.range(of: $0, options: .literal) != nil }
    }

    static func searchTerms(in query: String) -> [String] {
        fold(query).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Trims the text and collapses whitespace, including line breaks.
    static func singleLine(_ text: String) -> String {
        // Leaves room for whitespace that gets collapsed.
        let start = text.drop(while: \.isWhitespace).prefix(maxTitleLength * 5)
        let words = start.split(whereSeparator: \.isWhitespace)
        return truncate(words.joined(separator: " "), to: maxTitleLength)
    }

    static func truncate(_ text: String, to maxLength: Int) -> String {
        let prefix = text.prefix(maxLength)
        return prefix.endIndex == text.endIndex ? text : prefix + "…"
    }

    static func fileTitle(_ urls: [URL]) -> String {
        guard let first = urls.first else { return "No files" }
        let name = singleLine(first.lastPathComponent)
        return urls.count == 1 ? name : "\(name) and \(urls.count - 1) more"
    }

    /// Whether the text consists of nothing but a web address.
    static func isLink(_ text: String) -> Bool {
        guard text.utf8.count <= maxLinkLength else { return false }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.contains(where: \.isWhitespace),
              let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              let host = url.host()
        else { return false }
        return ["http", "https"].contains(scheme) && !host.isEmpty
    }
}
