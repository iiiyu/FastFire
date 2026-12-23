import Foundation

/// The built-in commands: the clipboard and dictionary modes, and Settings.
@MainActor
public final class CommandProvider: ResultProvider {
    struct Command {
        let keywords: [String]
        let result: SearchResult

        /// A single letter would put a command under nearly every query.
        func matches(_ query: String) -> Bool {
            query.count >= 2 && keywords.contains { $0.hasPrefix(query) }
        }
    }

    static let commands = [
        Command(
            keywords: ["clipboard history", "history", "cb", "paste", "剪贴板", "粘贴板", "剪切板"],
            result: SearchResult(
                id: "command:clipboard",
                title: "Clipboard History",
                subtitle: "Search what you copied",
                icon: .symbol("doc.on.clipboard"),
                action: .enterMode(.clipboard)
            )
        ),
        Command(
            keywords: ["dictionary", "define", "look up", "lookup", "词典", "字典", "查词"],
            result: SearchResult(
                id: "command:dictionary",
                title: "Look Up Word",
                subtitle: "Search the system dictionaries",
                icon: .symbol("character.book.closed"),
                action: .enterMode(.dictionary)
            )
        ),
        Command(
            keywords: ["settings", "preferences", "fastfire", "设置", "偏好设置"],
            result: SearchResult(
                id: "command:settings",
                title: "FastFire Settings",
                subtitle: "Shortcut, keyboard, startup and clipboard",
                icon: .symbol("gearshape"),
                action: .openSettings
            )
        ),
    ]

    public init() {}

    /// An empty query lists every command, which makes them discoverable.
    public func results(for query: String) -> [SearchResult] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = query.isEmpty ? Self.commands : Self.commands.filter { $0.matches(query) }
        return matches.map(\.result)
    }
}
