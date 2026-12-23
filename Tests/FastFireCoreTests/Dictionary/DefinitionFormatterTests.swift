import Testing
@testable import FastFireCore

/// Entries in the shapes that `DCSCopyTextDefinition` returns, each with its formatted text.
private let entries: [(raw: String, formatted: String)] = [
    // English, with pronunciation, bullets and sections.
    (
        "box | bäks | noun 1 a container: a box of 2 pens. • its contents. 2 a small theater area. "
            + "verb (boxes) [with object] put in a box. PHRASES box clever act shrewdly. "
            + "ORIGIN Old English, from Latin.",
        """
        box | bäks |
        noun
        1 a container: a box of 2 pens.
        • its contents.
        2 a small theater area.
        verb (boxes) [with object] put in a box.

        PHRASES box clever act shrewdly.

        ORIGIN Old English, from Latin.
        """
    ),
    // Thesaurus: no pronunciation, and antonyms in the middle of the senses.
    (
        "dim verb 1 dim the lamp. turn down. ANTONYMS brighten. 2 it dimmed. fade.",
        """
        dim
        verb
        1 dim the lamp. turn down.
        ANTONYMS brighten.
        2 it dimmed. fade.
        """
    ),
    // English-Chinese, with lettered parts of speech and circled senses.
    (
        "hi | BrE hʌɪ | A. noun 问候 wènhòu B. transitive verb ① (greet) 打招呼 dǎ zhāohu; ② British 嘿 hēi",
        """
        hi | BrE hʌɪ |
        A. noun 问候 wènhòu
        B. transitive verb
        ① (greet) 打招呼 dǎ zhāohu;
        ② British 嘿 hēi
        """
    ),
    // Chinese.
    ("苹果 píngguǒ 名 落叶乔木。果实也叫苹果。", "苹果 píngguǒ\n名 落叶乔木。果实也叫苹果。"),
    ("开心 kāixīn ①形 高兴。玩得开心 ②动 取笑。", "开心 kāixīn\n①形 高兴。玩得开心\n②动 取笑。"),
    ("吃 1 chī 形 结巴。 短语 口吃", "吃 1 chī\n形 结巴。\n\n短语 口吃"),
]

@Test(arguments: entries)
func formatsEntries(raw: String, formatted: String) {
    #expect(DefinitionFormatter.format(raw) == formatted)
}

@Test(arguments: entries.map(\.raw) + [
    "", " ", "•", "▸a▸b", "noun", "1 2 3", "A. B. C.", "。①。②", "a\u{3000}b • c", "👩‍👩‍👧 noun 1 e\u{301}",
    "PHRASES", "PHRASAL VERBS", "ORIGIN 1 ORIGIN",
])
func formattingNeverLosesText(raw: String) {
    let formatted = DefinitionFormatter.format(raw)
    #expect(withoutWhitespace(formatted) == withoutWhitespace(raw))
    #expect(DefinitionFormatter.format(formatted) == formatted)
}

private func withoutWhitespace(_ text: String) -> String {
    text.filter { !$0.isWhitespace }
}

@Test(arguments: [
    // Labels in running text.
    "x | x | noun used as a verb in speech",
    "x | x | noun see sense 1 of this",
    // Quantities, years and numbers out of order.
    "x | x | noun he paid 5 dollars in 1984",
    "x | x | noun wins by 1",
    // Initials and cross-references.
    "x | x | noun by A. Smith",
    "x | x | noun 见“打”①",
])
func runningTextStaysOnOneLine(raw: String) {
    #expect(DefinitionFormatter.format(raw).split(separator: "\n").count == 2)
}

@Test func homographNumberStaysWithHeadword() {
    #expect(DefinitionFormatter.format("set 1 | set | verb put") == "set 1 | set |\nverb put")
}

@Test func headwordMayBeALabel() {
    #expect(DefinitionFormatter.format("noun | noun | noun a word") == "noun | noun |\nnoun a word")
}

@Test func everyPhraseMayRestartItsNumbering() {
    let raw = "go | gō | verb move. PHRASAL VERBS go off 1 explode. 2 leave. go on 1 continue. 2 happen."
    #expect(DefinitionFormatter.format(raw) == """
        go | gō |
        verb move.

        PHRASAL VERBS go off
        1 explode.
        2 leave. go on
        1 continue.
        2 happen.
        """)
}

@Test func derivativesKeepTheirLabels() {
    let raw = "x | x | noun y. DERIVATIVES xish | xish | adjective xly | xly | adverb ORIGIN Latin."
    #expect(DefinitionFormatter.format(raw) == """
        x | x |
        noun y.

        DERIVATIVES xish | xish | adjective xly | xly | adverb

        ORIGIN Latin.
        """)
}

@Test func existingLineBreaksAreKept() {
    #expect(DefinitionFormatter.format("iPhone\nA phone.\n\nMore.\n") == "iPhone\nA phone.\n\nMore.")
}

@Test(arguments: [
    ("cat | kat | noun a pet. • a lion.", "noun a pet. • a lion."),
    ("一心一意 指意念专一。", "一心一意 指意念专一。"),
    ("iPhone\nA phone.\n\nMore.", "A phone. More."),
    ("", ""),
])
func summaryIsOneLineWithoutHeadword(raw: String, summary: String) {
    #expect(DefinitionFormatter.summary(of: raw) == summary)
}

@Test(arguments: [
    ("aaaa bbbb cccc", 14, "aaaa bbbb cccc"),
    ("aaaa bbbb cccc", 12, "aaaa bbbb…"),
    ("字字字字字字", 4, "字字字字…"),
    ("字 " + String(repeating: "字", count: 40), 30, "字 " + String(repeating: "字", count: 28) + "…"),
])
func longSummariesAreTruncated(raw: String, maxLength: Int, summary: String) {
    #expect(DefinitionFormatter.summary(of: raw, maxLength: maxLength) == summary)
}

@Test(arguments: [
    ("", []),
    ("a  b", [("", "a"), ("  ", "b")]),
    ("a•b", [("", "a"), ("", "•b")]),
    ("好。②坏", [("", "好。"), ("", "②坏")]),
    ("见①", [("", "见①")]),
    ("a ", [("", "a"), (" ", "")]),
] as [(String, [(String, String)])])
func tokenizes(text: String, expected: [(String, String)]) {
    let tokens = DefinitionToken.tokenize(text)
    #expect(tokens == expected.map { DefinitionToken(gap: $0.0, text: $0.1) })
    #expect(tokens.map { $0.gap + $0.text }.joined() == text)
}
