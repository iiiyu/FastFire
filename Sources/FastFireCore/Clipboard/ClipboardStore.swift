import Foundation
import os

/// The clipboard history, optionally persisted to disk.
@MainActor
public final class ClipboardStore {
    /// Newest first.
    public private(set) var items: [ClipboardItem] = []

    /// Lowering this deletes the oldest items.
    public var limit: Int {
        didSet {
            guard items.count > limit else { return }
            trim()
            save()
        }
    }

    private let saveDelay: Duration
    private let file: ClipboardHistoryFile?
    private var pendingSave: Task<Void, Never>?
    /// Serial, so that an older snapshot can never overwrite a newer one.
    private let diskQueue = DispatchQueue(label: "FastFire.ClipboardStore", qos: .utility)

    private nonisolated static let logger = Logger(subsystem: "FastFire", category: "Clipboard")

    public static var defaultFileURL: URL {
        URL.applicationSupportDirectory.appending(path: "FastFire/clipboard-history.json")
    }

    /// - Parameter fileURL: Where to persist the history; nil keeps it in memory only.
    ///   The file's directory is made private to the user.
    public convenience init(fileURL: URL?, limit: Int = 200) {
        self.init(fileURL: fileURL, limit: limit, saveDelay: .seconds(1))
    }

    init(fileURL: URL?, limit: Int, saveDelay: Duration) {
        self.limit = max(0, limit)
        self.saveDelay = saveDelay
        let candidate = fileURL.map(ClipboardHistoryFile.init)
        do {
            items = Array(try candidate?.read().prefix(self.limit) ?? [])
            file = candidate
        } catch {
            Self.logger.error("Unreadable clipboard history: \(error)")
            file = Self.movingAside(candidate)
        }
    }

    /// Returns nil, i.e. memory only, if the file could not be moved: saving would destroy it.
    private static func movingAside(_ file: ClipboardHistoryFile?) -> ClipboardHistoryFile? {
        do {
            try file?.moveAside()
            return file
        } catch {
            logger.error("Could not move clipboard history aside: \(error)")
            return nil
        }
    }

    /// Adds content at the top. Content that is already present moves there and keeps its id.
    public func add(_ content: ClipboardItem.Content, sourceApp: String?, at date: Date) {
        let existing = items.firstIndex { $0.content == content }.map { items.remove(at: $0) }
        let item = ClipboardItem(
            id: existing?.id ?? UUID(),
            content: content,
            copiedAt: date,
            sourceApp: sourceApp
        )
        items.insert(item, at: 0)
        trim()
        scheduleSave()
    }

    private func trim() {
        items.removeLast(max(0, items.count - limit))
    }

    public func item(id: UUID) -> ClipboardItem? {
        items.first { $0.id == id }
    }

    public func delete(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items.remove(at: index)
        save()
    }

    public func clear() {
        items = []
        cancelPendingSave()
        writeToDisk { try $0.removeAll() }
    }

    /// Blocks until all changes are on disk. Call before the app terminates.
    public func flush() {
        if pendingSave != nil { save() }
        waitForDisk()
    }

    /// Blocks until the writes that were already started are done.
    func waitForDisk() {
        diskQueue.sync {}
    }

    /// Batches changes. The delay isn't restarted, so constant copying can't postpone saving.
    private func scheduleSave() {
        guard file != nil, pendingSave == nil else { return }
        pendingSave = Task { [weak self, saveDelay] in
            try? await Task.sleep(for: saveDelay)
            guard !Task.isCancelled else { return }
            self?.save()
        }
    }

    private func save() {
        cancelPendingSave()
        writeToDisk { [items] in try $0.write(items) }
    }

    private func cancelPendingSave() {
        pendingSave?.cancel()
        pendingSave = nil
    }

    private func writeToDisk(_ operation: @escaping @Sendable (ClipboardHistoryFile) throws -> Void) {
        guard let file else { return }
        diskQueue.async {
            do {
                try operation(file)
            } catch {
                Self.logger.error("Could not update clipboard history: \(error)")
            }
        }
    }
}
