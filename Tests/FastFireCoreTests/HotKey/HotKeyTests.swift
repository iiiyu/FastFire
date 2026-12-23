import Carbon.HIToolbox
import Foundation
import Testing
@testable import FastFireCore

extension HotKey {
    static let samples = [Modifiers.option, .control, [.shift, .command], [.option, .command]].map {
        HotKey(keyCode: UInt32(kVK_Space), modifiers: $0)
    }
}

@Test func defaultHotKey() {
    #expect(HotKey.default.displayString == "⌥Space")
    #expect(HotKey.default.isUsable)
}

@Test(arguments: [
    (kVK_ANSI_K, .command, "⌘K"),
    (kVK_F5, HotKey.Modifiers([.command, .shift, .option, .control]), "⌃⌥⇧⌘F5"),
    (kVK_LeftArrow, [], "←"),
    (999, .option, "⌥Key 999"),
] as [(Int, HotKey.Modifiers, String)])
func displaysHotKey(keyCode: Int, modifiers: HotKey.Modifiers, expected: String) {
    #expect(HotKey(keyCode: UInt32(keyCode), modifiers: modifiers).displayString == expected)
}

@Test(arguments: [
    ([], 0),
    (.command, cmdKey),
    (.option, optionKey),
    (.control, controlKey),
    (.shift, shiftKey),
    (HotKey.Modifiers([.command, .option, .control, .shift]), cmdKey | optionKey | controlKey | shiftKey),
] as [(HotKey.Modifiers, Int)])
func convertsModifiersToCarbonAndBack(modifiers: HotKey.Modifiers, flags: Int) {
    #expect(modifiers.carbonFlags == UInt32(flags))
    #expect(HotKey.Modifiers(carbonFlags: UInt32(flags)) == modifiers)
}

@Test func ignoresOtherCarbonFlags() {
    #expect(HotKey.Modifiers(carbonFlags: UInt32(cmdKey | alphaLock)) == .command)
}

@Test(arguments: HotKey.samples)
func hotKeySurvivesCoding(hotKey: HotKey) throws {
    let data = try JSONEncoder().encode(hotKey)
    #expect(try JSONDecoder().decode(HotKey.self, from: data) == hotKey)
}

@Test(arguments: [([], false), (.shift, false), (.control, true), ([.shift, .command], true)]
    as [(HotKey.Modifiers, Bool)])
func usableHotKeysNeedAModifier(modifiers: HotKey.Modifiers, isUsable: Bool) {
    #expect(HotKey(keyCode: 0, modifiers: modifiers).isUsable == isUsable)
}
