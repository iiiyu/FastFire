import Foundation

/// What the launcher is currently searching.
public enum LauncherMode: String, Sendable, CaseIterable {
    /// Apps, calculator, commands and the Google fallback.
    case root
    case clipboard
    case dictionary
}

/// One row in the launcher's result list.
public struct SearchResult: Identifiable, Equatable, Sendable {
    /// Stable across queries, so the UI can keep the selection.
    public let id: String
    public let title: String
    public let subtitle: String?
    public let icon: ResultIcon
    /// Long-form text for the preview pane (a definition, a full clipboard entry).
    public let detail: String?
    /// Performed on Return or double-click.
    public let action: ResultAction
    /// Performed on ⌘⌫, if present.
    public let deleteAction: ResultAction?

    public init(
        id: String,
        title: String,
        subtitle: String? = nil,
        icon: ResultIcon,
        detail: String? = nil,
        action: ResultAction,
        deleteAction: ResultAction? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.detail = detail
        self.action = action
        self.deleteAction = deleteAction
    }
}

public enum ResultIcon: Equatable, Sendable {
    /// The Finder icon of the file at this URL.
    case file(URL)
    /// An SF Symbol name.
    case symbol(String)
}

/// A description of what to do; carried out by an `ActionPerforming`.
public enum ResultAction: Equatable, Sendable {
    case launchApp(URL)
    case openURL(URL)
    case copyText(String)
    case copyClipboardItem(UUID)
    case deleteClipboardItem(UUID)
    case enterMode(LauncherMode)
    case openSettings
}

/// What the launcher panel should do once an action was performed.
public enum ActionOutcome: Equatable, Sendable {
    case dismiss
    case refresh
    case changeMode(LauncherMode)
}
