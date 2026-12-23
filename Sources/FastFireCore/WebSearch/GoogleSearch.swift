import Foundation

public enum GoogleSearch {
    /// The results page for `query`, or nil if the query is blank.
    public static func url(for query: String) -> URL? {
        let query = query.trimmed
        guard !query.isEmpty, let encoded = query.strictlyPercentEncoded else { return nil }
        return URL(string: "https://www.google.com/search?q=\(encoded)")
    }
}
