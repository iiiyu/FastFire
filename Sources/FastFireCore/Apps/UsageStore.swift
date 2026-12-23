import Foundation

/// Remembers how often and how recently apps were launched.
@MainActor
public final class UsageStore {
    /// A launch count in which each launch fades over time.
    private struct Usage {
        var weight: Double
        var date: Date

        func weight(at now: Date) -> Double {
            let age = max(0, now.timeIntervalSince(date))
            return weight * exp2(-age / UsageStore.halfLife)
        }
    }

    /// Lower than the gap between good and poor matches, so usage only reorders similar ones.
    static let maximumBoost = 150
    static let maximumEntries = 200
    nonisolated static let halfLife: TimeInterval = 10 * 24 * 60 * 60
    static let defaultsKey = "appUsage"

    private let defaults: UserDefaults
    private let now: () -> Date
    private var usages: [String: Usage]

    public init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.now = now
        usages = Self.load(from: defaults)
    }

    public func recordLaunch(of url: URL) {
        let date = now()
        let weight = usages[url.path]?.weight(at: date) ?? 0
        usages[url.path] = Usage(weight: weight + 1, date: date)
        removeExcessEntries(keeping: url.path, at: date)
        save()
    }

    /// From 0 for never or long ago up to, but not including, `maximumBoost`.
    public func boost(for url: URL) -> Int {
        guard let weight = usages[url.path]?.weight(at: now()) else { return 0 }
        return Int(Double(Self.maximumBoost) * weight / (weight + 4))
    }

    /// Keeps the newest entry even though it is often the lightest; it could never grow otherwise.
    private func removeExcessEntries(keeping path: String, at date: Date) {
        while usages.count > Self.maximumEntries {
            let lightest = usages
                .filter { $0.key != path }
                .min { $0.value.weight(at: date) < $1.value.weight(at: date) }
            guard let lightest else { return }
            usages[lightest.key] = nil
        }
    }

    private func save() {
        let stored = usages.mapValues { [$0.weight, $0.date.timeIntervalSinceReferenceDate] }
        defaults.set(stored, forKey: Self.defaultsKey)
    }

    private static func load(from defaults: UserDefaults) -> [String: Usage] {
        let stored = defaults.dictionary(forKey: defaultsKey) ?? [:]
        return stored.compactMapValues { value in
            guard let numbers = value as? [Double], numbers.count == 2,
                  numbers.allSatisfy(\.isFinite), numbers[0] > 0
            else { return nil }
            return Usage(weight: numbers[0], date: Date(timeIntervalSinceReferenceDate: numbers[1]))
        }
    }
}
