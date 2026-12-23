import Foundation
import Testing
@testable import FastFireCore

@MainActor
struct HotKeyPreferenceTests {
    private let suite: TemporaryDefaults
    private var defaults: UserDefaults { suite.defaults }

    init() throws {
        suite = try TemporaryDefaults()
    }

    @Test func startsWithTheDefault() {
        #expect(HotKeyPreference(defaults: defaults).hotKey == .default)
    }

    @Test(arguments: HotKey.presets)
    func persists(hotKey: HotKey) {
        HotKeyPreference(defaults: defaults).hotKey = hotKey
        #expect(HotKeyPreference(defaults: defaults).hotKey == hotKey)
    }

    @Test(arguments: ["", "garbage", "{}", #"{"keyCode":-1,"modifiers":1}"#, #"{"keyCode":0,"modifiers":0}"#])
    func badDataFallsBackToTheDefault(json: String) {
        defaults.set(Data(json.utf8), forKey: HotKeyPreference.key)
        #expect(HotKeyPreference(defaults: defaults).hotKey == .default)
    }

    @Test func wrongTypeFallsBackToTheDefault() {
        defaults.set("⌥Space", forKey: HotKeyPreference.key)
        #expect(HotKeyPreference(defaults: defaults).hotKey == .default)
    }
}
