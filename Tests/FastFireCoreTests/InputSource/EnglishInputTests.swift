import Foundation
import Testing
@testable import FastFireCore

@MainActor
private final class FakeInputSources: InputSources {
    var currentID: String?
    var asciiLayoutIDs = [us]
    private(set) var selected: [String] = []

    init(currentID: String?) {
        self.currentID = currentID
    }

    func select(id: String) {
        selected.append(id)
        currentID = id
    }
}

private let us = "com.apple.keylayout.US"
private let abc = "com.apple.keylayout.ABC"
private let british = "com.apple.keylayout.British"
private let pinyin = "com.apple.inputmethod.SCIM.ITABC"

@MainActor
struct EnglishInputTests {
    private let suite: TemporaryDefaults
    private let sources = FakeInputSources(currentID: pinyin)
    private let input: EnglishInput

    init() throws {
        suite = try TemporaryDefaults()
        input = EnglishInput(defaults: suite.defaults, sources: sources, settleDelay: .seconds(60))
        input.isEnabled = true
    }

    @Test func isOffByDefault() throws {
        let fresh = try TemporaryDefaults()
        let input = EnglishInput(defaults: fresh.defaults, sources: sources, settleDelay: .seconds(60))
        #expect(!input.isEnabled)
        input.begin()
        input.end()
        #expect(sources.selected.isEmpty)
    }

    @Test func settingIsPersisted() {
        #expect(EnglishInput(defaults: suite.defaults, sources: sources, settleDelay: .seconds(60)).isEnabled)
    }

    @Test func switchesAndRestores() {
        input.begin()
        #expect(sources.currentID == us)
        input.end()
        #expect(sources.currentID == pinyin)
    }

    @Test func keepsTheUsersChoiceWhileOpen() {
        input.begin()
        sources.currentID = british
        input.begin()
        #expect(sources.currentID == british)
        input.end()
        #expect(sources.currentID == pinyin)
    }

    @Test func reselectsWhenTheSystemOverridesTheStart() async {
        let input = EnglishInput(defaults: suite.defaults, sources: sources, settleDelay: .milliseconds(20))
        input.begin()
        sources.currentID = pinyin
        #expect(await eventually { sources.currentID == us })
        input.end()
        #expect(sources.currentID == pinyin)
    }

    @Test func endingCancelsTheRecheck() async throws {
        let input = EnglishInput(defaults: suite.defaults, sources: sources, settleDelay: .milliseconds(20))
        input.begin()
        input.end()
        try await Task.sleep(for: .milliseconds(100))
        #expect(sources.currentID == pinyin)
    }

    @Test func restoresEvenIfTurnedOffMeanwhile() {
        input.begin()
        input.isEnabled = false
        input.end()
        #expect(sources.currentID == pinyin)
    }

    @Test func endingTwiceRestoresOnce() {
        input.begin()
        input.end()
        input.end()
        #expect(sources.selected == [us, pinyin])
    }

    @Test func leavesEnglishAlone() {
        sources.currentID = us
        input.begin()
        input.end()
        #expect(sources.selected.isEmpty)
    }

    @Test func doesNothingWithoutALatinLayout() {
        sources.asciiLayoutIDs = []
        input.begin()
        #expect(sources.selected.isEmpty)
    }

    @Test(arguments: [
        ([abc, us], us), ([british, abc], abc), ([british], british), ([], nil),
    ] as [([String], String?)])
    func prefersUS(ids: [String], expected: String?) {
        #expect(EnglishInput.englishID(in: ids) == expected)
    }
}

/// Only reads the system's state.
@MainActor
struct SystemInputSourcesTests {
    @Test func listsLayouts() {
        let sources = SystemInputSources()
        #expect(sources.currentID?.isEmpty == false)
        #expect(!sources.asciiLayoutIDs.isEmpty)
    }
}
