import Foundation

/// The names an app bundle declares.
///
/// Reads the files directly because `Bundle` caches its contents for the life of the process,
/// and would miss updates to an app.
struct BundleNames {
    let bundleIdentifier: String?
    /// The names in Info.plist, followed by those localized for the given languages.
    let names: [String]

    init(url: URL, languages: [String]) {
        let info = CFBundleCopyInfoDictionaryForURL(url as CFURL) as? [String: Any] ?? [:]
        let resources = url.appending(path: "Contents/Resources", directoryHint: .isDirectory)
        bundleIdentifier = info["CFBundleIdentifier"] as? String
        names = Self.names(in: info) + Self.localizedNames(in: resources, languages: languages)
    }

    private static func names(in info: [String: Any]) -> [String] {
        ["CFBundleDisplayName", "CFBundleName"].compactMap { info[$0] as? String }
    }

    private static func localizedNames(in resources: URL, languages: [String]) -> [String] {
        let table = propertyList(at: resources.appending(path: "InfoPlist.loctable"))
        let localizations = Set(table.keys).union(localizationFolders(in: resources)).sorted()
        return languages.flatMap { language -> [String] in
            guard let localization = bestMatch(for: language, in: localizations) else { return [] }
            let strings = resources.appending(path: "\(localization).lproj/InfoPlist.strings")
            let tableEntry = table[localization] as? [String: Any] ?? [:]
            return names(in: tableEntry) + names(in: propertyList(at: strings))
        }
    }

    private static func localizationFolders(in resources: URL) -> [String] {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: resources.path)) ?? []
        return files.filter { $0.hasSuffix(".lproj") }.map { String($0.dropLast(".lproj".count)) }
    }

    /// The localization the system would use for a language, or nil if it would fall back to another one.
    static func bestMatch(for language: String, in localizations: [String]) -> String? {
        let match = Bundle.preferredLocalizations(from: localizations, forPreferences: [language]).first
        guard let match, languageCode(of: match) == languageCode(of: language) else { return nil }
        return match
    }

    private static func languageCode(of identifier: String) -> String? {
        Locale(identifier: identifier).language.languageCode?.identifier
    }

    private static func propertyList(at url: URL) -> [String: Any] {
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil)
        else { return [:] }
        return plist as? [String: Any] ?? [:]
    }
}
