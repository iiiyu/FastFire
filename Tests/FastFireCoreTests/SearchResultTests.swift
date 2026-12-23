import Foundation
import Testing
@testable import FastFireCore

@Test func optionalFieldsDefaultToNil() {
    let result = SearchResult(id: "a", title: "A", icon: .symbol("star"), action: .copyText("a"))
    #expect(result.subtitle == nil)
    #expect(result.detail == nil)
    #expect(result.deleteAction == nil)
}
