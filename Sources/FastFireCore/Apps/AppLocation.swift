import Foundation

/// Describes the folder an app is in, the way Finder would.
enum AppLocation {
    static func description(of app: URL, home: URL = .homeDirectory) -> String {
        let folder = app.deletingLastPathComponent().path
        if folder == "/System/Library/CoreServices" || folder.hasPrefix("/System/Library/CoreServices/") {
            return "System"
        }
        if let subfolders = subfolders(of: folder, below: home.path) {
            return (["~"] + subfolders).joined(separator: "/")
        }
        // Finder shows these as one folder, so the difference would only confuse.
        for root in ["/Applications", "/System/Applications", "/System/Cryptexes/App/System/Applications"] {
            if let subfolders = subfolders(of: folder, below: root) {
                return (["Applications"] + subfolders).joined(separator: " › ")
            }
        }
        return folder
    }

    /// The path components between two folders, or nil if one does not contain the other.
    private static func subfolders(of folder: String, below root: String) -> [String]? {
        guard folder == root || folder.hasPrefix(root + "/") else { return nil }
        return folder.dropFirst(root.count).split(separator: "/").map(String.init)
    }
}
