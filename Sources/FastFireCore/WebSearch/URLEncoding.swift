import Foundation

extension String {
    /// Encodes everything but RFC 3986 unreserved characters, so the result is safe in any
    /// part of a URL. `URLComponents` would leave "+" alone, which servers read as a space.
    var strictlyPercentEncoded: String? {
        addingPercentEncoding(withAllowedCharacters: .urlUnreserved)
    }

    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension CharacterSet {
    /// Spelled out because `.alphanumerics` includes non-ASCII letters.
    fileprivate static let urlUnreserved = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )
}
