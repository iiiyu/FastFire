import Foundation

/// Formats results the same way in every locale, so that they can be pasted back in.
enum ResultFormatter {
    private static let significantDigits = 15
    /// `Decimal` holds 38 digits; the integers in between are shown exactly.
    private static let plainMagnitudes = -8...38

    /// The value without grouping, such as "1234.5" or "1.5e50".
    static func plain(_ value: Decimal) -> String {
        guard !value.isZero else { return "0" }
        guard plainMagnitudes.contains(value.magnitudeExponent) else { return scientific(value) }
        return value.roundingFraction(toSignificantDigits: significantDigits).description
    }

    /// The value with thousands separators, such as "1,234.5".
    static func grouped(_ value: Decimal) -> String {
        let plain = plain(value)
        guard !plain.contains("e") else { return plain }
        let sign = plain.hasPrefix("-") ? "-" : ""
        let parts = plain.dropFirst(sign.count).split(separator: ".", maxSplits: 1)
        let integer = parts.first.map(groupThousands) ?? ""
        return sign + ([integer] + parts.dropFirst().map(String.init)).joined(separator: ".")
    }

    static func groupThousands(_ digits: Substring) -> String {
        var result = ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index).isMultiple(of: 3) { result.append(",") }
            result.append(digit)
        }
        return result
    }

    private static func scientific(_ value: Decimal) -> String {
        let rounded = value.rounded(toSignificantDigits: significantDigits)
        let digits = rounded.significantDigits
        let fraction = digits.dropFirst()
        let mantissa = digits.prefix(1) + (fraction.isEmpty ? "" : ".\(fraction)")
        return "\(value < 0 ? "-" : "")\(mantissa)e\(rounded.magnitudeExponent - 1)"
    }
}
