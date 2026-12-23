import Foundation

/// Finds the installed applications.
public struct AppScanner: Sendable {
    /// Folders to search, and single apps to include.
    let roots: [URL]
    private let languages: [String]

    /// How many folders deep to look below a root.
    static let maximumDepth = 3

    public static var defaultRoots: [URL] {
        [
            URL(filePath: "/Applications", directoryHint: .isDirectory),
            URL(filePath: "/System/Applications", directoryHint: .isDirectory),
            URL.homeDirectory.appending(path: "Applications", directoryHint: .isDirectory),
            URL(filePath: "/System/Library/CoreServices/Applications", directoryHint: .isDirectory),
            URL(filePath: "/System/Library/CoreServices/Finder.app", directoryHint: .isDirectory),
            // Safari lives here; the link to it in /Applications is not guaranteed.
            URL(filePath: "/System/Cryptexes/App/System/Applications", directoryHint: .isDirectory),
        ]
    }

    public init(roots: [URL] = AppScanner.defaultRoots) {
        self.init(roots: roots, languages: Locale.preferredLanguages)
    }

    init(roots: [URL], languages: [String]) {
        self.roots = roots
        self.languages = languages
    }

    /// Returns the apps sorted by name. Reads many files, so call it off the main thread.
    public func scan() -> [AppRecord] {
        var search = AppSearch()
        for root in roots {
            search.visit(root, depth: 0)
        }
        return search.apps.map(record).sorted {
            ($0.name.lowercased(), $0.url.path) < ($1.name.lowercased(), $1.url.path)
        }
    }

    private func record(for url: URL) -> AppRecord {
        let bundle = BundleNames(url: url, languages: languages)
        let name = Self.withoutAppExtension(FileManager.default.displayName(atPath: url.path))
        let fileName = Self.withoutAppExtension(url.lastPathComponent)
        return AppRecord(
            url: url,
            name: name,
            aliases: Self.aliases(from: [fileName] + bundle.names, excluding: name),
            bundleIdentifier: bundle.bundleIdentifier
        )
    }

    static func withoutAppExtension(_ name: String) -> String {
        name.lowercased().hasSuffix(".app") ? String(name.dropLast(".app".count)) : name
    }

    /// Drops names that would match exactly the same queries as an earlier one.
    static func aliases(from names: [String], excluding name: String) -> [String] {
        var seen = [SearchText(name)]
        return names.map(withoutAppExtension).filter { alias in
            let text = SearchText(alias)
            guard !text.isEmpty, !seen.contains(text) else { return false }
            seen.append(text)
            return true
        }
    }
}

/// The state of one walk through the file system.
private struct AppSearch {
    private(set) var apps: [URL] = []
    /// Resolved paths of apps and folders, which prevents both duplicates and link cycles.
    private var visited: Set<String> = []

    mutating func visit(_ url: URL, depth: Int) {
        let target = url.resolvingSymlinksInPath()
        guard let values = try? target.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey, .isHiddenKey]),
              values.isDirectory == true,
              // Checked on the target because the link to Safari in /Applications is itself hidden.
              depth == 0 || values.isHidden != true
        else { return }

        // Either end of a link may have the extension.
        if [url, target].contains(where: { $0.pathExtension.lowercased() == "app" }) {
            if visited.insert(target.path).inserted { apps.append(url) }
        } else if values.isPackage != true, depth <= AppScanner.maximumDepth {
            if visited.insert(target.path).inserted { visitContents(of: url, depth: depth) }
        }
    }

    private mutating func visitContents(of url: URL, depth: Int) {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []
        for name in names.sorted() where !name.hasPrefix(".") {
            visit(url.appending(path: name), depth: depth + 1)
        }
    }
}
