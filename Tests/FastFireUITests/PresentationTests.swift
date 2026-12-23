import FastFireCore
import Foundation
import Testing
@testable import FastFireUI

struct PresentationTests {
    @Test func onlyModesHaveAChip() {
        #expect(LauncherMode.allCases.map(\.chipTitle) == [nil, "Clipboard", "Dictionary"])
    }

    @Test func placeholdersDiffer() {
        #expect(Set(LauncherMode.allCases.map(\.placeholder)).count == LauncherMode.allCases.count)
    }

    @Test func emptyMessageMentionsTheQuery() {
        #expect(LauncherMode.dictionary.emptyMessage(for: "xyz").contains("xyz"))
        #expect(LauncherMode.clipboard.emptyMessage(for: "") != LauncherMode.clipboard.emptyMessage(for: "x"))
    }

    @Test(arguments: [
        (LauncherMode.root, true, "Close"),
        (.clipboard, true, "Back"),
        (.root, false, "Clear"),
        (.dictionary, false, "Clear"),
    ])
    func escapeHint(mode: LauncherMode, isQueryEmpty: Bool, label: String) {
        #expect(KeyHint.escape(mode: mode, isQueryEmpty: isQueryEmpty).label == label)
    }

    @Test func actionHints() {
        #expect(KeyHint.actions(for: nil).isEmpty)
        #expect(KeyHint.actions(for: .fake("a")).map(\.label) == ["Copy"])
        #expect(KeyHint.actions(for: .fake("a", deletable: true)).map(\.label) == ["Delete", "Copy"])
    }

    @Test(arguments: [
        ("", ""),
        ("short", "short"),
        ("exactly 10", "exactly 10"),
        ("ééééééé", "ééééééé"),
        ("more than ten", "more than " + PreviewText.truncationNote),
    ])
    func previewIsBounded(detail: String, expected: String) {
        #expect(PreviewText.make(from: detail, maxLength: 10) == expected)
    }

    @Test func spokenDescriptionSkipsMissingParts() {
        let app = SearchResult(
            id: "a", title: "Safari", subtitle: "Application", icon: .symbol("x"), action: .copyText("")
        )
        #expect(app.spokenDescription == "Safari, Application")
        #expect(SearchResult.fake("Safari").spokenDescription == "Safari")
    }
}
