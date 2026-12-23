import Foundation

/// Makes the run-on text of `DCSCopyTextDefinition` readable.
///
/// Only whitespace ever changes, so a wrong guess costs a stray line break but never any text.
enum DefinitionFormatter {
    static func format(_ definition: String) -> String {
        var scanner = DefinitionScanner(tokens: DefinitionToken.tokenize(definition.trimmed))
        return scanner.formatted()
    }

    /// The start of the definition on one line, without the headword and its pronunciation.
    static func summary(of definition: String, maxLength: Int = 140) -> String {
        let lines = format(definition).split(whereSeparator: \.isNewline)
        let body = lines.count > 1 ? lines.dropFirst() : lines[...]
        let words = body.joined(separator: " ").split(whereSeparator: \.isWhitespace)
        return truncate(words.joined(separator: " "), to: maxLength)
    }

    private static func truncate(_ text: String, to maxLength: Int) -> String {
        guard text.count > maxLength else { return text }
        let head = text.prefix(maxLength)
        // Chinese text may have no space to cut at, or only one near the start.
        guard let space = head.lastIndex(of: " "),
              head.distance(from: space, to: head.endIndex) < 20
        else { return head + "…" }
        return head[..<space] + "…"
    }
}
