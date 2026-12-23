import Foundation

/// Optionally switches to an English keyboard while the launcher is open. It switches only at the
/// start, so the user can still choose another input source.
@MainActor
public final class EnglishInput {
    static let defaultsKey = "startsWithEnglishInput"
    /// U.S. and ABC, in order of preference.
    static let preferredIDs = ["com.apple.keylayout.US", "com.apple.keylayout.ABC"]

    private let defaults: UserDefaults
    private let sources: any InputSources
    private let settleDelay: Duration
    private var previousID: String?
    private var recheck: Task<Void, Never>?

    public convenience init(defaults: UserDefaults = .standard) {
        self.init(defaults: defaults, sources: SystemInputSources(), settleDelay: .milliseconds(80))
    }

    init(defaults: UserDefaults, sources: any InputSources, settleDelay: Duration) {
        self.defaults = defaults
        self.sources = sources
        self.settleDelay = settleDelay
    }

    /// Off unless the user turns it on.
    public var isEnabled: Bool {
        get { defaults.bool(forKey: Self.defaultsKey) }
        set { defaults.set(newValue, forKey: Self.defaultsKey) }
    }

    public func begin() {
        guard isEnabled, recheck == nil else { return }
        selectEnglish()
        // macOS restores the input source of a newly focused window asynchronously, which now and
        // then overrides the selection. The delay is too short for the user to have switched.
        recheck = Task { [weak self, settleDelay] in
            try? await Task.sleep(for: settleDelay)
            if !Task.isCancelled { self?.selectEnglish() }
        }
    }

    /// Goes back to the input source from before `begin`, which belongs to the user's other apps.
    public func end() {
        recheck?.cancel()
        recheck = nil
        guard let previousID else { return }
        self.previousID = nil
        sources.select(id: previousID)
    }

    private func selectEnglish() {
        guard let current = sources.currentID,
              let english = Self.englishID(in: sources.asciiLayoutIDs),
              current != english else { return }
        previousID = previousID ?? current
        sources.select(id: english)
    }

    /// Falls back to another Latin layout, such as British or Dvorak, if neither U.S. nor ABC is on.
    static func englishID(in ids: [String]) -> String? {
        preferredIDs.first(where: ids.contains) ?? ids.first
    }
}
