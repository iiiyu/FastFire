import CoreServices
import Foundation

public protocol DictionaryLookingUp: Sendable {
    /// The plain-text definition of `term`, or nil if there is none.
    func definition(of term: String) -> String?
}

/// Looks terms up in the dictionaries enabled in Dictionary.app.
public struct SystemDictionary: DictionaryLookingUp {
    public init() {}

    public func definition(of term: String) -> String? {
        guard !term.isEmpty else { return nil }
        let range = CFRange(location: 0, length: term.utf16.count)
        return DCSCopyTextDefinition(nil, term as CFString, range)?.takeRetainedValue() as String?
    }
}
