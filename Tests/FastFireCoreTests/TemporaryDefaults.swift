import Foundation

/// An empty defaults suite that is deleted together with this object.
final class TemporaryDefaults {
    let defaults: UserDefaults
    private let folder: TemporaryFolder

    struct Unavailable: Error {}

    init() throws {
        folder = try TemporaryFolder()
        // A path keeps the file out of ~/Library/Preferences, where removing a suite leaves an empty one.
        let path = folder.url.appending(path: "defaults").path
        guard let defaults = UserDefaults(suiteName: path) else { throw Unavailable() }
        self.defaults = defaults
    }
}
