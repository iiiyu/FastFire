import Foundation
@testable import FastFireCore

/// A unique folder that is deleted together with this object.
final class TemporaryFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appending(path: "FastFireTests-\(UUID().uuidString)", directoryHint: .isDirectory)
            .resolvingSymlinksInPath()
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    @discardableResult
    func makeFolder(_ path: String) throws -> URL {
        let folder = url.appending(path: path)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    @discardableResult
    func makeApp(_ path: String, info: [String: Any] = [:]) throws -> URL {
        let app = try makeFolder(path)
        try writePropertyList(info, to: "\(path)/Contents/Info.plist")
        return app
    }

    func writePropertyList(_ content: [String: Any], to path: String) throws {
        let file = url.appending(path: path)
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let data = try PropertyListSerialization.data(fromPropertyList: content, format: .xml, options: 0)
        try data.write(to: file)
    }

    func link(_ path: String, to target: URL) throws {
        try FileManager.default.createSymbolicLink(at: url.appending(path: path), withDestinationURL: target)
    }
}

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

extension AppRecord {
    static func stub(_ name: String, aliases: [String] = [], in folder: String = "/Applications") -> AppRecord {
        AppRecord(url: URL(filePath: "\(folder)/\(name).app"), name: name, aliases: aliases)
    }
}
