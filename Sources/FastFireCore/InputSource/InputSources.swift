import Carbon.HIToolbox

/// The keyboard layouts and input methods turned on in System Settings, replaceable in tests.
@MainActor
protocol InputSources {
    var currentID: String? { get }
    /// Enabled keyboard layouts that can type ASCII.
    var asciiLayoutIDs: [String] { get }
    func select(id: String)
}

struct SystemInputSources: InputSources {
    var currentID: String? {
        TISCopyCurrentKeyboardInputSource().flatMap { Self.id(of: $0.takeRetainedValue()) }
    }

    var asciiLayoutIDs: [String] {
        let filter: [CFString: Any] = [
            kTISPropertyInputSourceType: kTISTypeKeyboardLayout as Any,
            kTISPropertyInputSourceIsASCIICapable: true,
            kTISPropertyInputSourceIsSelectCapable: true,
        ]
        return Self.sources(matching: filter).compactMap(Self.id)
    }

    func select(id: String) {
        guard let source = Self.sources(matching: [kTISPropertyInputSourceID: id]).first else { return }
        TISSelectInputSource(source)
    }

    private static func sources(matching filter: [CFString: Any]) -> [TISInputSource] {
        let list = TISCreateInputSourceList(filter as CFDictionary, false)?.takeRetainedValue()
        return list as? [TISInputSource] ?? []
    }

    private static func id(of source: TISInputSource) -> String? {
        guard let pointer = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return nil }
        return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String
    }
}
