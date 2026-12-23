import Foundation

/// Keeps the list of installed apps up to date.
@MainActor
public final class AppIndex {
    public private(set) var apps: [AppRecord] = []
    /// Called after `apps` changed.
    public var onChange: (() -> Void)?

    private let folders: [URL]
    private let debounce: Duration
    private let scan: @Sendable () async -> [AppRecord]
    private var watcher: FolderWatcher?
    private var initialScan: Task<Void, Never>?
    private var pendingRefresh: Task<Void, Never>?
    private var firstPendingChange: ContinuousClock.Instant?
    private var lastStartedScan = 0
    private var lastAppliedScan = 0

    /// Rescan at least this often while changes keep coming in.
    private static let maximumDelay = Duration.seconds(15)

    public convenience init(scanner: AppScanner = AppScanner()) {
        self.init(
            folders: scanner.roots.filter { $0.pathExtension != "app" },
            scan: { scanner.scan() }
        )
    }

    init(
        folders: [URL],
        debounce: Duration = .seconds(1),
        scan: @escaping @Sendable () async -> [AppRecord]
    ) {
        self.folders = folders
        self.debounce = debounce
        self.scan = scan
    }

    /// Scans once, then again whenever apps are installed or removed.
    public func start() {
        guard initialScan == nil else { return }
        // Watch first, so that no change is missed between the scan and the watch.
        watcher = FolderWatcher(folders: folders, latency: 0.5) { [weak self] in
            Task { @MainActor in self?.foldersChanged() }
        }
        initialScan = Task { [weak self] in await self?.refresh() }
    }

    public func stop() {
        watcher = nil
        initialScan?.cancel()
        initialScan = nil
        pendingRefresh?.cancel()
        pendingRefresh = nil
        firstPendingChange = nil
    }

    public func refresh() async {
        lastStartedScan += 1
        let number = lastStartedScan
        let scan = scan
        let result = await Task.detached(priority: .userInitiated) { await scan() }.value

        // Scans can finish out of order; never replace a result by one from an older scan.
        guard !Task.isCancelled, number > lastAppliedScan else { return }
        lastAppliedScan = number
        guard result != apps else { return }
        apps = result
        onChange?()
    }

    private func foldersChanged() {
        // A change may still arrive from a watcher that was just stopped.
        guard watcher != nil else { return }
        let now = ContinuousClock.now
        let first = firstPendingChange ?? now
        firstPendingChange = first
        let deadline = min(now + debounce, first + Self.maximumDelay)

        pendingRefresh?.cancel()
        pendingRefresh = Task { [weak self] in
            try? await Task.sleep(until: deadline, clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.refreshAfterChange()
        }
    }

    private func refreshAfterChange() {
        firstPendingChange = nil
        // Separate from `pendingRefresh`, so that the next change does not cancel a running scan.
        Task { await refresh() }
    }
}
