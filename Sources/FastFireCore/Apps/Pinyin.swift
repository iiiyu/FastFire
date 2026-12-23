import Foundation

enum Pinyin {
    /// The syllables of a name containing Chinese characters, "微信" → "wei xin", or nil if it has none.
    static func syllables(of text: String) -> String? {
        guard text.contains(where: \.isIdeographic) else { return nil }
        let prepared = readings.reduce(text) { text, reading in
            text.replacingOccurrences(of: reading.key, with: " \(reading.value) ")
        }
        guard let latin = prepared.applyingTransform(.mandarinToLatin, reverse: false) else { return nil }
        return latin
            .decomposedStringWithCanonicalMapping
            // Input methods use "v" for "ü".
            .replacingOccurrences(of: "u\u{308}", with: "v", options: .literal)
            .folding(options: .diacriticInsensitive, locale: nil)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    /// Words common in app names for which the system transform picks the wrong reading.
    private static let readings = [
        "音乐": "yin yue",
        "音樂": "yin yue",
        "乐谱": "yue pu",
        "乐器": "yue qi",
        "银行": "yin hang",
        "銀行": "yin hang",
        "行情": "hang qing",
        "会计": "kuai ji",
    ]
}
