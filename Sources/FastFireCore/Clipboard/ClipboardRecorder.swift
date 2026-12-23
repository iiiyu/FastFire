import Foundation

/// The clipboard history together with the user's settings for it.
@MainActor
public final class ClipboardRecorder {
    public static let limits = [50, 100, 200, 500, 1000]
    static let defaultLimit = 200
    static let pausedKey = "clipboardRecordingPaused"
    static let limitKey = "clipboardHistoryLimit"

    public let store: ClipboardStore
    private let monitor: ClipboardMonitor
    private let defaults: UserDefaults

    public convenience init() {
        let store = ClipboardStore(
            fileURL: ClipboardStore.defaultFileURL,
            limit: Self.storedLimit(in: .standard)
        )
        self.init(store: store, monitor: ClipboardMonitor(store: store), defaults: .standard)
    }

    init(store: ClipboardStore, monitor: ClipboardMonitor, defaults: UserDefaults) {
        self.store = store
        self.monitor = monitor
        self.defaults = defaults
    }

    public func start() {
        if isRecording { monitor.start() }
    }

    /// Also writes unsaved changes to disk.
    public func stop() {
        monitor.stop()
        store.flush()
    }

    /// Turning this off keeps the existing history.
    public var isRecording: Bool {
        get { !defaults.bool(forKey: Self.pausedKey) }
        set {
            defaults.set(!newValue, forKey: Self.pausedKey)
            if newValue {
                monitor.start()
            } else {
                monitor.stop()
            }
        }
    }

    /// Lowering this deletes the oldest entries.
    public var limit: Int {
        get { Self.storedLimit(in: defaults) }
        set {
            defaults.set(newValue, forKey: Self.limitKey)
            store.limit = newValue
        }
    }

    static func storedLimit(in defaults: UserDefaults) -> Int {
        let stored = defaults.integer(forKey: limitKey)
        return limits.contains(stored) ? stored : defaultLimit
    }
}
