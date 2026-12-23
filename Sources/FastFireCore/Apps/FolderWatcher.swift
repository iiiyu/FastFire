import CoreServices
import Foundation

/// Reports changes anywhere below a set of folders until it is deallocated.
final class FolderWatcher {
    private let stream: FSEventStreamRef

    /// `onChange` is called on a private queue.
    init?(folders: [URL], latency: TimeInterval, onChange: @escaping @Sendable () -> Void) {
        let handler = Handler(onChange)
        // Balanced by the stream's own retain, so a late callback never sees a freed object.
        defer { withExtendedLifetime(handler) {} }
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(handler).toOpaque(),
            retain: { info in
                guard let info else { return nil }
                return UnsafeRawPointer(Unmanaged<Handler>.fromOpaque(info).retain().toOpaque())
            },
            release: { info in
                guard let info else { return }
                Unmanaged<Handler>.fromOpaque(info).release()
            },
            copyDescription: nil
        )
        guard let stream = FSEventStreamCreate(
            nil,
            { _, info, _, _, _, _ in
                guard let info else { return }
                Unmanaged<Handler>.fromOpaque(info).takeUnretainedValue().onChange()
            },
            &context,
            folders.map(\.path) as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            latency,
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagNone)
        ) else { return nil }

        self.stream = stream
        FSEventStreamSetDispatchQueue(stream, DispatchQueue(label: "FastFire.FolderWatcher"))
        FSEventStreamStart(stream)
    }

    deinit {
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }

    private final class Handler: Sendable {
        let onChange: @Sendable () -> Void

        init(_ onChange: @escaping @Sendable () -> Void) {
            self.onChange = onChange
        }
    }
}
