import Carbon.HIToolbox

/// The system side of `HotKeyCenter`, replaceable in tests.
@MainActor
protocol HotKeyRegistering: AnyObject {
    /// Called with the ID of a pressed hotkey; returns whether it was handled.
    var onPress: ((UInt32) -> Bool)? { get set }

    /// The hotkey stays registered for as long as the returned object lives.
    func register(_ hotKey: HotKey, id: UInt32) throws -> AnyObject
}

/// Registers hotkeys with Carbon, which unlike event taps needs no Accessibility permission.
@MainActor
final class CarbonHotKeyRegistrar: HotKeyRegistering {
    /// "FFHK"; tells our hotkeys from those of other code in the process.
    nonisolated static let signature: OSType = 0x4646_484B

    var onPress: ((UInt32) -> Bool)?
    private let systemHotKeys: () -> Set<HotKey>
    private var eventHandler: CarbonEventHandler?

    init(systemHotKeys: @escaping () -> Set<HotKey> = SystemHotKeys.enabled) {
        self.systemHotKeys = systemHotKeys
    }

    func register(_ hotKey: HotKey, id: UInt32) throws -> AnyObject {
        guard !systemHotKeys().contains(hotKey) else { throw HotKeyError.usedBySystem(hotKey) }
        try installEventHandlerIfNeeded()
        var reference: EventHotKeyRef?
        let status = RegisterEventHotKey(
            hotKey.keyCode,
            hotKey.modifiers.carbonFlags,
            EventHotKeyID(signature: Self.signature, id: id),
            GetApplicationEventTarget(),
            0,
            &reference
        )
        guard status == noErr, let reference else {
            throw HotKeyError.registrationFailed(hotKey, status: status)
        }
        return CarbonHotKeyRegistration(reference: reference)
    }

    func installEventHandlerIfNeeded() throws {
        guard eventHandler == nil else { return }
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        var reference: EventHandlerRef?
        // The pointer is unretained: `eventHandler` belongs to self, so the callback is
        // removed before self is gone.
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            handleHotKeyEvent,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &reference
        )
        guard status == noErr, let reference else {
            throw HotKeyError.handlerInstallationFailed(status: status)
        }
        eventHandler = CarbonEventHandler(reference: reference)
    }
}

/// Carbon calls this on the main thread, from the application's event loop.
private func handleHotKeyEvent(
    _: EventHandlerCallRef?, event: EventRef?, userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let userData, let id = hotKeyID(of: event) else { return OSStatus(eventNotHandledErr) }
    // The strong reference keeps the registrar alive even if the handler releases its owner.
    let registrar = Unmanaged<CarbonHotKeyRegistrar>.fromOpaque(userData).takeUnretainedValue()
    let isHandled = MainActor.assumeIsolated { registrar.onPress?(id) ?? false }
    return isHandled ? noErr : OSStatus(eventNotHandledErr)
}

private func hotKeyID(of event: EventRef?) -> UInt32? {
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )
    guard status == noErr, hotKeyID.signature == CarbonHotKeyRegistrar.signature else { return nil }
    return hotKeyID.id
}

// These own a Carbon reference each, because the deinit of a main-actor class can't touch
// its non-Sendable properties.

private final class CarbonHotKeyRegistration {
    private let reference: EventHotKeyRef

    init(reference: EventHotKeyRef) {
        self.reference = reference
    }

    deinit {
        UnregisterEventHotKey(reference)
    }
}

private final class CarbonEventHandler {
    private let reference: EventHandlerRef

    init(reference: EventHandlerRef) {
        self.reference = reference
    }

    deinit {
        RemoveEventHandler(reference)
    }
}
