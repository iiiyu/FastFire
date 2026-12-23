import Foundation
import Testing
@testable import FastFireCore

struct AppScannerTests {
    private let folder: TemporaryFolder

    init() throws {
        folder = try TemporaryFolder()
    }

    private func scan(languages: [String] = ["en"]) -> [AppRecord] {
        AppScanner(roots: [folder.url], languages: languages).scan()
    }

    @Test func findsAppsInPlainFolders() throws {
        try folder.makeApp("Beta.app")
        try folder.makeApp("Utilities/alpha.app")
        try folder.makeApp("1/2/3/Deep.app")
        try folder.makeApp("1/2/3/4/Too Deep.app")
        #expect(scan().map(\.name) == ["alpha", "Beta", "Deep"])
    }

    @Test func skipsEverythingElse() throws {
        try folder.makeApp("Outer.app/Contents/Helpers/Inner.app")
        try folder.makeApp(".Hidden.app")
        try folder.makeApp(".hidden/App.app")
        try folder.makeApp("Plugin.bundle/Nested.app")
        try Data().write(to: folder.url.appending(path: "File.app"))
        var flagged = try folder.makeApp("Flagged.app")
        var values = URLResourceValues()
        values.isHidden = true
        try flagged.setResourceValues(values)
        #expect(scan().map(\.name) == ["Outer"])
    }

    @Test func acceptsAppAsRoot() throws {
        let app = try folder.makeApp("Single.app")
        #expect(AppScanner(roots: [app]).scan().map(\.name) == ["Single"])
    }

    @Test func ignoresMissingRoots() {
        #expect(AppScanner(roots: [folder.url.appending(path: "missing")]).scan() == [])
    }

    @Test func followsLinksOnce() throws {
        let elsewhere = try TemporaryFolder()
        let app = try elsewhere.makeApp("Linked.app")
        try elsewhere.makeApp("Suite/Member.app")
        try folder.link("Linked.app", to: app)
        try folder.link("Second Link.app", to: app)
        try folder.link("Suite", to: elsewhere.url.appending(path: "Suite"))
        try folder.link("Cycle", to: folder.url)
        try folder.link("Broken.app", to: elsewhere.url.appending(path: "missing.app"))

        let paths = scan().map(\.url.path)
        #expect(paths == ["Linked.app", "Suite/Member.app"].map { folder.url.appending(path: $0).path })
    }

    @Test func findsAppBehindHiddenLink() throws {
        let elsewhere = try TemporaryFolder()
        try folder.link("Browser.app", to: elsewhere.makeApp("Browser.app"))
        let link = folder.url.appending(path: "Browser.app").path
        try #require(lchflags(link, UInt32(UF_HIDDEN)) == 0)
        #expect(scan().map(\.name) == ["Browser"])
    }

    @Test func listsAppInOverlappingRootsOnce() throws {
        try folder.makeApp("Sub/App.app")
        let scanner = AppScanner(roots: [folder.url, folder.url.appending(path: "Sub")])
        #expect(scanner.scan().count == 1)
    }

    @Test func readsNamesFromBundle() throws {
        try folder.makeApp("Fusion-macOS.app", info: [
            "CFBundleIdentifier": "test.fusion",
            "CFBundleName": "Fusion",
            "CFBundleDisplayName": "Fusion Pro",
        ])
        try folder.writePropertyList(
            ["CFBundleDisplayName": "剪映"],
            to: "Fusion-macOS.app/Contents/Resources/zh-Hans.lproj/InfoPlist.strings"
        )
        try folder.writePropertyList(
            ["CFBundleDisplayName": "Schnitt"],
            to: "Fusion-macOS.app/Contents/Resources/de.lproj/InfoPlist.strings"
        )

        let app = try #require(scan(languages: ["en-US", "zh-Hans-CN"]).first)
        let names = Set([app.name] + app.aliases)
        #expect(app.bundleIdentifier == "test.fusion")
        #expect(names == ["Fusion-macOS", "Fusion", "Fusion Pro", "剪映"])
    }

    @Test func readsNamesFromLocalizationTable() throws {
        try folder.makeApp("Weather.app")
        try folder.writePropertyList(
            ["zh_CN": ["CFBundleName": "天气"], "en": ["CFBundleName": "Weather"]],
            to: "Weather.app/Contents/Resources/InfoPlist.loctable"
        )
        let app = try #require(scan(languages: ["zh-Hans-CN"]).first)
        #expect(app.aliases == ["天气"])
        #expect(app.score(for: SearchText("tq")) != nil)
    }

    @Test func toleratesBrokenBundle() throws {
        try folder.makeFolder("Broken.app/Contents")
        try Data("garbage".utf8).write(to: folder.url.appending(path: "Broken.app/Contents/Info.plist"))
        let app = try #require(scan().first)
        #expect(app.name == "Broken")
        #expect(app.aliases == [])
        #expect(app.bundleIdentifier == nil)
    }

    @Test(arguments: [("Safari.app", "Safari"), ("Safari.APP", "Safari"), ("Web.app Tool", "Web.app Tool"), ("X", "X")])
    func removesExtension(fileName: String, expected: String) {
        #expect(AppScanner.withoutAppExtension(fileName) == expected)
    }

    @Test func removesRedundantAliases() {
        let aliases = AppScanner.aliases(from: ["code", "Code.app", "VS Code", "vs code", ""], excluding: "Code")
        #expect(aliases == ["VS Code"])
    }

    @Test(arguments: [
        ("zh-Hans-NZ", ["en", "zh_CN", "zh_TW"], "zh_CN"),
        ("zh-Hans-CN", ["en", "zh-Hans"], "zh-Hans"),
        ("en-US", ["de", "en"], "en"),
        ("fr-FR", ["en", "de"], nil),
        ("fr-FR", [], nil),
    ] as [(String, [String], String?)])
    func choosesLocalization(language: String, localizations: [String], expected: String?) {
        #expect(BundleNames.bestMatch(for: language, in: localizations) == expected)
    }

    @Test func defaultRootsContainSafariAndFinder() {
        let identifiers = AppScanner().scan().compactMap(\.bundleIdentifier)
        #expect(identifiers.filter { $0 == "com.apple.Safari" }.count == 1)
        #expect(identifiers.filter { $0 == "com.apple.finder" }.count == 1)
    }
}
