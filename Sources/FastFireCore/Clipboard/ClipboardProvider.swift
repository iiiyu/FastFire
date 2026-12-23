import Foundation

/// Lists and searches the clipboard history.
@MainActor
public final class ClipboardProvider: ResultProvider {
    private let store: ClipboardStore
    private let now: () -> Date
    /// Previews are too slow to create for the whole history on every keystroke. They never
    /// become outdated, because an item's content doesn't change.
    private var previews: [ClipboardItem.ID: ClipboardPreview] = [:]

    private let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        // The rest of the interface is in English, too.
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }()

    public init(store: ClipboardStore, now: @escaping () -> Date = Date.init) {
        self.store = store
        self.now = now
    }

    public func results(for query: String) -> [SearchResult] {
        updatePreviews()
        let terms = ClipboardPreview.searchTerms(in: query)
        let now = now()
        return store.items.compactMap { item in
            guard let preview = previews[item.id], preview.matches(terms) else { return nil }
            return result(for: item, preview: preview, now: now)
        }
    }

    /// Also drops the previews of deleted items.
    private func updatePreviews() {
        let current = store.items.map { ($0.id, previews[$0.id] ?? ClipboardPreview($0.content)) }
        previews = Dictionary(current) { first, _ in first }
    }

    private func result(for item: ClipboardItem, preview: ClipboardPreview, now: Date) -> SearchResult {
        SearchResult(
            id: "clipboard:\(item.id.uuidString)",
            title: preview.title,
            subtitle: subtitle(for: item, now: now),
            icon: preview.icon,
            detail: preview.detail,
            action: .copyClipboardItem(item.id),
            deleteAction: .deleteClipboardItem(item.id)
        )
    }

    private func subtitle(for item: ClipboardItem, now: Date) -> String {
        [item.sourceApp, relativeTime(from: item.copiedAt, to: now)]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    func relativeTime(from date: Date, to now: Date) -> String {
        guard now.timeIntervalSince(date) >= 60 else { return "Just now" }
        return relativeDateFormatter.localizedString(for: date, relativeTo: now)
    }
}
