import Foundation
import Testing
@testable import FastFireCore

struct SearchTextTests {
    @Test(arguments: [
        ("Visual Studio Code", ["visual", "studio", "code"]),
        ("QuickTime Player", ["quick", "time", "player"]),
        ("VLCPlayer", ["vlc", "player"]),
        ("macOS", ["mac", "os"]),
        ("1Password", ["1", "password"]),
        ("iTerm2", ["i", "term", "2"]),
        ("VideoFusion-macOS", ["video", "fusion", "mac", "os"]),
        ("QQ音乐", ["qq", "音", "乐"]),
        ("Baldur's Gate", ["baldurs", "gate"]),
        ("  Café  ", ["cafe"]),
        ("ＡＢＣ", ["abc"]),
        ("notepad++", ["notepad++"]),
        ("", []),
        ("--", []),
    ])
    func splitsIntoFoldedWords(raw: String, words: [String]) {
        #expect(SearchText(raw).words.map(string) == words)
    }

    @Test func keepsTokensWhole() {
        #expect(SearchText("My QuickTime-Player").tokens.map(string) == ["my", "quicktime", "player"])
    }

    @Test func locatesWordsInCompactText() {
        let text = SearchText("Visual Studio Code")
        #expect(string(text.compact) == "visualstudiocode")
        #expect(text.wordStarts == [0, 6, 12])
    }

    @Test(arguments: [("", true), (" - ", true), ("a", false), ("+", false)])
    func knowsWhetherItIsEmpty(raw: String, isEmpty: Bool) {
        #expect(SearchText(raw).isEmpty == isEmpty)
    }

    @Test func treatsComposedAndDecomposedTextAlike() {
        #expect(SearchText("한글") == SearchText("한글".decomposedStringWithCanonicalMapping))
    }

    private func string(_ units: [UInt16]) -> String {
        String(decoding: units, as: UTF16.self)
    }
}
