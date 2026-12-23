/// Walks the tokens of a definition and decides which of them start a new line.
struct DefinitionScanner {
    private enum Marker {
        case section(DefinitionLabels.Section)
        case letter(Character)
        case partOfSpeech
        case sense(Int)
        case item
    }

    private let tokens: [DefinitionToken]
    /// True until the first line break, that is, while in the headword and its pronunciation.
    private var isInHead = true
    private var section: DefinitionLabels.Section?
    private var lastLetter: Character?
    /// The number of the last sense; nil before the first part of speech.
    private var lastSense: Int?

    init(tokens: [DefinitionToken]) {
        self.tokens = tokens
    }

    mutating func formatted() -> String {
        var output = ""
        for index in tokens.indices {
            output += separator(before: index)
            output += tokens[index].text
        }
        return output
    }

    private mutating func separator(before index: Int) -> String {
        let gap = tokens[index].gap
        guard index > 0 else { return gap }
        let marker = marker(at: index)
        if let marker {
            advance(past: marker)
        }
        if gap.contains(where: \.isNewline) {
            isInHead = false
            return gap
        }
        guard let marker else { return gap }
        // "A. noun" stays on one line.
        if case .partOfSpeech = marker, isSectionLetter(tokens[index - 1].text) { return gap }
        isInHead = false
        return startsParagraph(marker) ? "\n\n" : "\n"
    }

    private func startsParagraph(_ marker: Marker) -> Bool {
        guard case .section(let section) = marker else { return false }
        return section != .note
    }

    private mutating func advance(past marker: Marker) {
        switch marker {
        case .section(.note), .item:
            break
        case .section(let section):
            self.section = section
            lastSense = section == .phrases ? 0 : nil
        case .letter(let letter):
            section = nil
            lastLetter = letter
            lastSense = 0
        case .partOfSpeech:
            section = nil
            lastSense = 0
        case .sense(let number):
            lastSense = number
        }
    }

    private func marker(at index: Int) -> Marker? {
        if startsItem(tokens[index].text) { return .item }
        if let section = startedSection(at: index) { return .section(section) }
        if let letter = sectionLetter(at: index) { return .letter(letter) }
        if startsPartOfSpeech(at: index) { return .partOfSpeech }
        return senseNumber(at: index).map(Marker.sense)
    }

    // MARK: - Bullets and sections

    private func startsItem(_ text: String) -> Bool {
        guard let first = text.first else { return false }
        return DefinitionToken.bullets.contains(first) || DefinitionToken.isCircledNumber(first)
    }

    private func startedSection(at index: Int) -> DefinitionLabels.Section? {
        DefinitionLabels.sections.first { matches($0.words, at: index) }?.section
    }

    /// Letters count only in order (A, B, C…) and before lowercase or Chinese text, which
    /// leaves out initials such as "George A. Smith".
    private func sectionLetter(at index: Int) -> Character? {
        let text = tokens[index].text
        guard isSectionLetter(text), let letter = text.first,
              letter == nextLetter,
              let next = tokenText(at: index + 1)?.first, next.isLetter, !next.isUppercase
        else { return nil }
        return letter
    }

    private func isSectionLetter(_ text: String) -> Bool {
        text.count == 2 && text.last == "." && text.first.map { ("A"..."Z").contains($0) } == true
    }

    private var nextLetter: Character? {
        guard let lastLetter else { return "A" }
        return lastLetter.asciiValue.map { Character(UnicodeScalar($0 + 1)) }
    }

    // MARK: - Parts of speech

    private func startsPartOfSpeech(at index: Int) -> Bool {
        // Derivatives are listed as "lightish adjective lightless adjective".
        guard section != .derivatives,
              // Before "|", it is the pronunciation of a word such as "noun" itself.
              let next = tokenText(at: index + 1), next != "|"
        else { return false }
        if DefinitionLabels.chinesePartsOfSpeech.contains(tokens[index].text) { return true }
        guard DefinitionLabels.partsOfSpeech.contains(where: { matches($0, at: index) }) else { return false }
        // Elsewhere, "noun" is just a word in a sentence.
        return isInHead || isSectionLetter(tokens[index - 1].text) || followsBoundary(index)
    }

    // MARK: - Numbered senses

    /// Numbers count only in order, which leaves out most quantities and years.
    private func senseNumber(at index: Int) -> Int? {
        guard let lastSense, let number = Self.number(in: tokens[index].text),
              // "|" starts a pronunciation, so this numbers a homograph.
              let next = tokenText(at: index + 1), next != "|"
        else { return nil }
        // Each phrase may start again at 1, even after a preposition ("go on 1 continue").
        if section == .phrases, number == 1 { return number }
        guard number == lastSense + 1,
              followsBoundary(index) || !DefinitionLabels.wordsBeforeQuantities.contains(tokens[index - 1].text)
        else { return nil }
        return number
    }

    private static func number(in text: String) -> Int? {
        guard text.count <= 2, text.allSatisfy({ ("0"..."9").contains($0) }) else { return nil }
        return Int(text)
    }

    // MARK: - Helpers

    private func followsBoundary(_ index: Int) -> Bool {
        guard let last = tokens[index - 1].text.last else { return false }
        return DefinitionToken.sentenceEnds.contains(last) || "|)]）】”’".contains(last)
    }

    private func matches(_ label: [String], at index: Int) -> Bool {
        tokens[index...].prefix(label.count).map(\.text) == label
    }

    private func tokenText(at index: Int) -> String? {
        tokens.indices.contains(index) ? tokens[index].text : nil
    }
}
