import Foundation
import Testing

/// An empty defaults suite that is deleted together with this object.
final class TemporaryDefaults {
    let defaults: UserDefaults
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory
            .appending(path: "FastFireTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // A path keeps the file out of ~/Library/Preferences.
        defaults = try #require(UserDefaults(suiteName: folder.appending(path: "defaults").path))
    }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }
}
