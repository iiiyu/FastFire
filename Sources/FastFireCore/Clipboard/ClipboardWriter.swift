import AppKit

/// Puts content on the pasteboard and records it in the history.
///
/// It records content itself, instead of leaving that to `ClipboardMonitor`, because the
/// monitor would attribute it to whichever app happens to be frontmost.
@MainActor
public final class ClipboardWriter {
    private let store: ClipboardStore
    private let pasteboard: any PasteboardWriting
    private let now: () -> Date

    public init(
        store: ClipboardStore,
        pasteboard: any PasteboardWriting = NSPasteboard.general,
        now: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.pasteboard = pasteboard
        self.now = now
    }

    public func copy(text: String) {
        _ = copy(.text(text), sourceApp: "FastFire")
    }

    /// Copies an item of the history, which moves it to the top.
    /// - Returns: Whether the item exists and could be copied.
    public func copy(itemID: UUID) -> Bool {
        guard let item = store.item(id: itemID) else { return false }
        return copy(item.content, sourceApp: item.sourceApp)
    }

    private func copy(_ content: ClipboardItem.Content, sourceApp: String?) -> Bool {
        guard pasteboard.write(content) else { return false }
        if content.isRecordable {
            store.add(content, sourceApp: sourceApp, at: now())
        }
        return true
    }
}
