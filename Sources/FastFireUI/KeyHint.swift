import FastFireCore

/// A key and what it does right now, as shown in the footer.
struct KeyHint: Equatable, Sendable {
    let key: String
    let label: String

    static func escape(mode: LauncherMode, isQueryEmpty: Bool) -> KeyHint {
        guard isQueryEmpty else { return KeyHint(key: "esc", label: "Clear") }
        return KeyHint(key: "esc", label: mode == .root ? "Close" : "Back")
    }

    static func actions(for result: SearchResult?) -> [KeyHint] {
        guard let result else { return [] }
        let primary = KeyHint(key: "↩", label: label(for: result.action))
        guard result.deleteAction != nil else { return [primary] }
        return [KeyHint(key: "⌘⌫", label: "Delete"), primary]
    }

    private static func label(for action: ResultAction) -> String {
        switch action {
        case .launchApp, .openURL, .enterMode, .openSettings: "Open"
        case .copyText, .copyClipboardItem: "Copy"
        case .deleteClipboardItem: "Delete"
        }
    }
}
