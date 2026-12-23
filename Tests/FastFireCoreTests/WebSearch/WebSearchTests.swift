import Foundation
import Testing
@testable import FastFireCore

@Test(arguments: [
    ("swift", "swift"),
    ("hello world", "hello%20world"),
    ("  padded\n", "padded"),
    ("c++", "c%2B%2B"),
    ("a&b=c", "a%26b%3Dc"),
    ("#tag", "%23tag"),
    ("100%", "100%25"),
    ("%20", "%2520"),
    ("a/b?c", "a%2Fb%3Fc"),
    ("苹果", "%E8%8B%B9%E6%9E%9C"),
    ("😀", "%F0%9F%98%80"),
    ("é", "%C3%A9"),
    ("a-b_c.d~e", "a-b_c.d~e"),
])
func googleURLEncodesQuery(query: String, encoded: String) {
    #expect(
        GoogleSearch.url(for: query)?.absoluteString == "https://www.google.com/search?q=\(encoded)"
    )
}

@Test(arguments: ["c++ & c#", "50% = ½?", "https://a.b/c?d=e&f#g", "你好 😀"])
func googleURLRoundTrips(query: String) throws {
    let url = try #require(GoogleSearch.url(for: query))
    let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
    #expect(items == [URLQueryItem(name: "q", value: query)])
}

@Test(arguments: ["", " ", "\n\t "])
@MainActor
func blankQueryHasNoWebSearch(query: String) {
    #expect(GoogleSearch.url(for: query) == nil)
    #expect(WebSearchProvider().results(for: query).isEmpty)
}

@Test @MainActor
func webSearchResultDescribesTheSearch() throws {
    let url = try #require(URL(string: "https://www.google.com/search?q=a%20b"))
    #expect(WebSearchProvider().results(for: " a b ") == [
        SearchResult(
            id: "web-search",
            title: "Search Google for “a b”",
            subtitle: "Open in your default browser",
            icon: .symbol("magnifyingglass"),
            action: .openURL(url)
        )
    ])
}
