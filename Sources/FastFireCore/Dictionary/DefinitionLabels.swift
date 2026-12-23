/// The words that structure the entries of Apple's English and Chinese dictionaries.
enum DefinitionLabels {
    enum Section {
        /// Phrases, each with its own numbered senses.
        case phrases
        case derivatives
        /// Prose about the whole entry, such as its origin.
        case prose
        /// Belongs to a single sense; the numbering goes on after it.
        case note
    }

    static let sections: [(words: [String], section: Section)] =
        labels(["PHRASES", "PHRASAL VERBS", "短语", "短语动词", "习语"], start: .phrases)
        + labels(["DERIVATIVES", "派生词"], start: .derivatives)
        + labels(["ORIGIN", "USAGE", "词源", "用法"], start: .prose)
        + labels(["SYNONYMS", "ANTONYMS"], start: .note)

    /// Each label is a list of words.
    static let partsOfSpeech: [[String]] = [
        "noun", "plural noun", "proper noun", "mass noun", "count noun",
        "verb", "transitive verb", "intransitive verb", "reflexive verb", "phrasal verb",
        "modal verb", "auxiliary verb",
        "adjective", "possessive adjective", "adverb", "pronoun", "possessive pronoun",
        "preposition", "conjunction", "interjection", "exclamation",
        "determiner", "possessive determiner", "predeterminer", "article", "definite article",
        "indefinite article", "number", "cardinal number", "ordinal number", "numeral",
        "abbreviation", "contraction", "symbol", "prefix", "suffix", "combining form",
        "infinitive particle",
    ].map(words(in:))

    static let chinesePartsOfSpeech: Set<String> = [
        "名", "动", "形", "副", "介", "连", "助", "代", "数", "量", "叹", "拟声",
        "名词", "动词", "形容词", "副词", "介词", "连词", "助词", "代词", "数词", "量词", "叹词",
        "拟声词", "及物动词", "不及物动词", "感叹词",
    ]

    /// A number after one of these is part of the sentence.
    static let wordsBeforeQuantities: Set<String> = [
        "a", "about", "an", "and", "at", "by", "for", "from", "in", "is", "of", "on", "or",
        "over", "sense", "senses", "than", "the", "to", "under", "with",
    ]

    private static func labels(
        _ labels: [String], start section: Section
    ) -> [(words: [String], section: Section)] {
        labels.map { (words(in: $0), section) }
    }

    private static func words(in label: String) -> [String] {
        label.split(separator: " ").map(String.init)
    }
}
