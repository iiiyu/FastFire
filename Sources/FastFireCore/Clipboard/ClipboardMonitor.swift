import AppKit

/// Records what is copied. macOS has no change notification for the pasteboard, so this polls.
@MainActor
public final class ClipboardMonitor {
    private let store: ClipboardStore
    private let pasteboard: any PasteboardReading
    private let interval: TimeInterval
    private let sourceApp: () -> String?
    private let now: () -> Date
    private var timer: Timer?
    private var lastChangeCount: Int

    /// - Parameter sourceApp: The name of the app that content is attributed to.
    public init(
        store: ClipboardStore,
        pasteboard: any PasteboardReading = NSPasteboard.general,
        interval: TimeInterval = 0.5,
        sourceApp: @escaping () -> String? = { NSWorkspace.shared.frontmostApplication?.localizedName },
        now: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.pasteboard = pasteboard
        self.interval = interval
        self.sourceApp = sourceApp
        self.now = now
        lastChangeCount = pasteboard.changeCount
    }

    var isRunning: Bool { timer != nil }

    /// Starts watching. What is on the pasteboard at this point is not recorded.
    public func start() {
        guard timer == nil else { return }
        lastChangeCount = pasteboard.changeCount
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] timer in
            guard let self else { return timer.invalidate() }
            MainActor.assumeIsolated { self.poll() }
        }
        timer.tolerance = interval / 5
        // Common modes, so that it also fires while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    /// Records the pasteboard's content if it changed since the last call.
    public func poll() {
        let changeCount = pasteboard.changeCount
        guard changeCount != lastChangeCount else { return }

        let types = Set(pasteboard.availableTypes)
        // Another app has cleared the pasteboard but may not have written to it yet, which
        // would not change the count again. So look again next time.
        guard !types.isEmpty else { return }
        lastChangeCount = changeCount

        guard types.isDisjoint(with: NSPasteboard.PasteboardType.excludedFromHistory),
              let content = readContent(types: types),
              content.isRecordable,
              // Otherwise the content may be newer than the types that were checked.
              pasteboard.changeCount == changeCount
        else { return }
        store.add(content, sourceApp: sourceApp(), at: now())
    }

    /// Prefers files, because Finder also provides their names as text.
    private func readContent(types: Set<NSPasteboard.PasteboardType>) -> ClipboardItem.Content? {
        if types.contains(.fileURL) {
            let urls = pasteboard.readFileURLs()
            if !urls.isEmpty { return .files(urls) }
        }
        guard types.contains(.string) else { return nil }
        return pasteboard.readText().map { .text($0) }
    }
}
