/// Bounds how much text the preview has to lay out.
enum PreviewText {
    /// A single long paragraph, such as minified code, has to be laid out as a whole.
    static let maxLength = 30_000
    static let truncationNote = "\n\n… Preview shortened"

    static func make(from detail: String, maxLength: Int = maxLength) -> String {
        // The byte count is cheap and never smaller than the character count.
        guard detail.utf8.count > maxLength else { return detail }
        let end = detail.unicodeScalars.index(
            detail.startIndex, offsetBy: maxLength, limitedBy: detail.endIndex
        )
        guard let end, end < detail.endIndex else { return detail }
        return String(detail.unicodeScalars[..<end]) + truncationNote
    }
}
