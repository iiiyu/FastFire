import FastFireCore

extension LauncherMode {
    var chipTitle: String? {
        switch self {
        case .root: nil
        case .clipboard: "Clipboard"
        case .dictionary: "Dictionary"
        }
    }

    var placeholder: String {
        switch self {
        case .root: "Search apps, calculate, or run a command…"
        case .clipboard: "Search clipboard history…"
        case .dictionary: "Look up a word…"
        }
    }

    func emptyMessage(for query: String) -> String {
        switch self {
        case .root: ""
        case .clipboard: query.isEmpty ? "Clipboard history is empty" : "No matching clipboard entries"
        case .dictionary: query.isEmpty ? "Type a word to look it up" : "No definition found for “\(query)”"
        }
    }
}
