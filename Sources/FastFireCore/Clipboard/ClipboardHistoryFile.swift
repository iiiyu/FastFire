import Foundation

/// The history on disk. Clipboard content is sensitive, so only the user may read it.
struct ClipboardHistoryFile: Sendable {
    let url: URL

    private var directory: URL { url.deletingLastPathComponent() }
    private var corruptPrefix: String { url.lastPathComponent + ".corrupt-" }

    /// Returns no items if the file does not exist yet.
    func read() throws -> [ClipboardItem] {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch CocoaError.fileReadNoSuchFile {
            return []
        }
        return try JSONDecoder().decode([ClipboardItem].self, from: data)
    }

    func write(_ items: [ClipboardItem]) throws {
        let data = try JSONEncoder().encode(items)
        // The directory is locked down first, so the file is never exposed, not even
        // between being written and getting its own permissions.
        try preparePrivateDirectory()
        try data.write(to: url, options: .atomic)
        try setPermissions(0o600, of: url)
    }

    /// Keeps an unreadable file for manual recovery instead of overwriting it.
    @discardableResult
    func moveAside() throws -> URL {
        let destination = directory.appending(path: corruptPrefix + UUID().uuidString)
        try FileManager.default.moveItem(at: url, to: destination)
        return destination
    }

    /// Removes the history, including files that were moved aside.
    func removeAll() throws {
        for file in try historyFiles() {
            try FileManager.default.removeItem(at: file)
        }
    }

    private func historyFiles() throws -> [URL] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try FileManager.default
            .contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter {
                $0.lastPathComponent == url.lastPathComponent
                    || $0.lastPathComponent.hasPrefix(corruptPrefix)
            }
    }

    private func preparePrivateDirectory() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try setPermissions(0o700, of: directory)
    }

    private func setPermissions(_ permissions: Int, of url: URL) throws {
        try FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: url.path)
    }
}
