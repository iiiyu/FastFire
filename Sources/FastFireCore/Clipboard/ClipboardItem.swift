import Foundation

/// One entry of the clipboard history.
public struct ClipboardItem: Codable, Equatable, Identifiable, Sendable {
    public enum Content: Codable, Equatable, Sendable {
        case text(String)
        case files([URL])
    }

    public let id: UUID
    public let content: Content
    public let copiedAt: Date
    /// Display name of the app the content was copied from.
    public let sourceApp: String?

    public init(id: UUID = UUID(), content: Content, copiedAt: Date, sourceApp: String? = nil) {
        self.id = id
        self.content = content
        self.copiedAt = copiedAt
        self.sourceApp = sourceApp
    }
}

extension ClipboardItem.Content {
    static let maxTextBytes = 1_000_000

    /// Whether the content belongs in the history: neither blank nor excessively large.
    var isRecordable: Bool {
        switch self {
        case .text(let text):
            text.utf8.count <= Self.maxTextBytes && text.contains { !$0.isWhitespace }
        case .files(let urls):
            !urls.isEmpty
        }
    }
}
