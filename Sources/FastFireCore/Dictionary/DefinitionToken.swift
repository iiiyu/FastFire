/// A run of non-whitespace text, together with the whitespace before it.
struct DefinitionToken: Equatable {
    var gap: String
    var text: String

    static let bullets: Set<Character> = ["•", "▸"]
    static let sentenceEnds: Set<Character> = [".", "!", "?", ";", "。", "！", "？", "；"]

    /// Splits at whitespace, and also before bullets and circled numbers that directly follow
    /// other text. Joining every gap and text gives back the input.
    static func tokenize(_ definition: String) -> [DefinitionToken] {
        var tokens: [DefinitionToken] = []
        var current = DefinitionToken(gap: "", text: "")
        for character in definition {
            let endsToken = character.isWhitespace || startsMarker(character, after: current.text.last)
            if endsToken, !current.text.isEmpty {
                tokens.append(current)
                current = DefinitionToken(gap: "", text: "")
            }
            if character.isWhitespace {
                current.gap.append(character)
            } else {
                current.text.append(character)
            }
        }
        if !current.text.isEmpty || !current.gap.isEmpty {
            tokens.append(current)
        }
        return tokens
    }

    static func isCircledNumber(_ character: Character) -> Bool {
        ("①"..."⑳").contains(character)
    }

    /// A circled number inside a sentence is a cross-reference (“见‘打’①”), not a new sense.
    private static func startsMarker(_ character: Character, after previous: Character?) -> Bool {
        guard let previous else { return false }
        return bullets.contains(character)
            || (isCircledNumber(character) && sentenceEnds.contains(previous))
    }
}
