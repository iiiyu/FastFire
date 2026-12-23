import Foundation
import Testing
@testable import FastFireCore

@MainActor
struct UsageStoreTests {
    private let suite: TemporaryDefaults
    private let clock = Clock()
    private let safari = URL(filePath: "/Applications/Safari.app")
    private let mail = URL(filePath: "/Applications/Mail.app")

    private final class Clock {
        var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        func advance(days: Double) { now += days * 24 * 60 * 60 }
    }

    init() throws {
        suite = try TemporaryDefaults()
    }

    private func makeStore() -> UsageStore {
        UsageStore(defaults: suite.defaults, now: { [clock] in clock.now })
    }

    @Test func unusedAppHasNoBoost() {
        #expect(makeStore().boost(for: safari) == 0)
    }

    @Test func boostGrowsWithLaunchesUpToMaximum() {
        let store = makeStore()
        store.recordLaunch(of: safari)
        let once = store.boost(for: safari)
        store.recordLaunch(of: safari)
        #expect(once > 0)
        #expect(store.boost(for: safari) > once)
        for _ in 0..<1000 { store.recordLaunch(of: safari) }
        #expect(store.boost(for: safari) < UsageStore.maximumBoost)
    }

    @Test func boostFadesToNothing() {
        let store = makeStore()
        store.recordLaunch(of: safari)
        let fresh = store.boost(for: safari)
        clock.advance(days: 10)
        let faded = store.boost(for: safari)
        #expect(faded > 0)
        #expect(faded < fresh)
        clock.advance(days: 365)
        #expect(store.boost(for: safari) == 0)
    }

    @Test func recentUseOutweighsOldHabit() {
        let store = makeStore()
        for _ in 0..<5 { store.recordLaunch(of: safari) }
        clock.advance(days: 60)
        store.recordLaunch(of: mail)
        #expect(store.boost(for: mail) > store.boost(for: safari))
    }

    @Test func toleratesClockSetBack() {
        let store = makeStore()
        store.recordLaunch(of: safari)
        let boost = store.boost(for: safari)
        clock.advance(days: -100)
        #expect(store.boost(for: safari) == boost)
    }

    @Test func persists() {
        let store = makeStore()
        store.recordLaunch(of: safari)
        #expect(makeStore().boost(for: safari) == store.boost(for: safari))
    }

    @Test func keepsLimitedNumberOfEntries() {
        let store = makeStore()
        store.recordLaunch(of: safari)
        store.recordLaunch(of: safari)
        let others = (0...UsageStore.maximumEntries).map { URL(filePath: "/Applications/\($0).app") }
        others.forEach(store.recordLaunch)

        let stored = suite.defaults.dictionary(forKey: UsageStore.defaultsKey)
        #expect(stored?.count == UsageStore.maximumEntries)
        #expect(store.boost(for: safari) > 0)
        #expect(others.last.map(store.boost) ?? 0 > 0)
    }

    @Test func ignoresMalformedData() {
        suite.defaults.set(
            ["/a": "text", "/b": [1.0], "/c": [-1.0, 0.0], safari.path: [1.0, 800_000_000.0]] as [String: Any],
            forKey: UsageStore.defaultsKey
        )
        let store = makeStore()
        #expect(["/a", "/b", "/c"].allSatisfy { store.boost(for: URL(filePath: $0)) == 0 })
        #expect(store.boost(for: safari) > 0)
    }
}
