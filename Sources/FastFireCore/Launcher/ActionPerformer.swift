import AppKit

/// The part of `NSWorkspace` that actions need.
@MainActor
public protocol WorkspaceOpening {
    func openApplication(at url: URL)
    func openURL(_ url: URL)
}

public struct SystemWorkspace: WorkspaceOpening {
    public init() {}

    public func openApplication(at url: URL) {
        NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, error in
            guard error != nil else { return }
            Task { @MainActor in NSSound.beep() }
        }
    }

    public func openURL(_ url: URL) {
        if !NSWorkspace.shared.open(url) { NSSound.beep() }
    }
}

/// Carries out the action of the result the user picked.
@MainActor
public final class ActionPerformer: ActionPerforming {
    private let workspace: any WorkspaceOpening
    private let usage: UsageStore
    private let clipboardStore: ClipboardStore
    private let clipboardWriter: ClipboardWriter
    private let openSettings: () -> Void

    public init(
        workspace: any WorkspaceOpening = SystemWorkspace(),
        usage: UsageStore,
        clipboardStore: ClipboardStore,
        clipboardWriter: ClipboardWriter,
        openSettings: @escaping () -> Void
    ) {
        self.workspace = workspace
        self.usage = usage
        self.clipboardStore = clipboardStore
        self.clipboardWriter = clipboardWriter
        self.openSettings = openSettings
    }

    public func perform(_ action: ResultAction) -> ActionOutcome {
        switch action {
        case .launchApp(let url):
            usage.recordLaunch(of: url)
            workspace.openApplication(at: url)
            return .dismiss
        case .openURL(let url):
            workspace.openURL(url)
            return .dismiss
        case .copyText(let text):
            clipboardWriter.copy(text: text)
            return .dismiss
        case .copyClipboardItem(let id):
            // The item may have been trimmed from the history since it was listed.
            return clipboardWriter.copy(itemID: id) ? .dismiss : .refresh
        case .deleteClipboardItem(let id):
            clipboardStore.delete(id: id)
            return .refresh
        case .enterMode(let mode):
            return .changeMode(mode)
        case .openSettings:
            openSettings()
            return .dismiss
        }
    }
}
