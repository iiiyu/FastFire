import Foundation

struct Tokenizer {
    private let characters: [Character]
    private var position = 0

    init(_ expression: String) {
        characters = Self.withoutOuterEqualsSigns(Array(Self.normalize(expression)))
    }

    mutating func tokenize() throws -> [Token] {
        var tokens: [Token] = []
        while let character = peek() {
            if character.isWhitespace {
                position += 1
            } else {
                tokens.append(try nextToken(startingWith: character))
            }
        }
        return tokens
    }

    // MARK: - Normalization

    /// Maps full-width forms and typographic operators to their ASCII equivalents.
    static func normalize(_ expression: String) -> String {
        // Chinese input methods type "……" for Shift-6.
        let source = expression.replacingOccurrences(of: "……", with: "^")
        var scalars = String.UnicodeScalarView()
        for scalar in source.unicodeScalars {
            scalars.append(asciiEquivalent(of: scalar))
        }
        return String(scalars)
    }

    private static func asciiEquivalent(of scalar: Unicode.Scalar) -> Unicode.Scalar {
        switch scalar {
        case "×", "·", "⋅": "*"
        case "÷": "/"
        case "−", "–": "-"
        case "。": "."
        case "\u{FF01}"..."\u{FF5E}": Unicode.Scalar(scalar.value - 0xFEE0) ?? scalar
        default: scalar
        }
    }

    private static func withoutOuterEqualsSigns(_ characters: [Character]) -> [Character] {
        var trimmed = characters.drop(while: \.isWhitespace)
        if trimmed.first == "=" { trimmed.removeFirst() }
        while trimmed.last?.isWhitespace == true { trimmed.removeLast() }
        if trimmed.last == "=" { trimmed.removeLast() }
        return Array(trimmed)
    }

    // MARK: - Scanning

    private func peek(ahead offset: Int = 0) -> Character? {
        let index = position + offset
        return index < characters.count ? characters[index] : nil
    }

    private mutating func nextToken(startingWith character: Character) throws -> Token {
        if character.isDigit || character == "." { return .number(try scanNumber()) }
        if character.isIdentifierLetter { return try scanIdentifier() }
        guard let symbol = Self.symbols[character] else {
            throw CalculatorError.unexpectedCharacter(character)
        }
        position += 1
        return symbol
    }

    private static let symbols: [Character: Token] = [
        "+": .plus, "-": .minus, "*": .times, "/": .divide, "^": .power,
        "%": .percent, "(": .leftParenthesis, ")": .rightParenthesis,
    ]

    private mutating func scan(while predicate: (Character) -> Bool) -> String {
        let start = position
        while let character = peek(), predicate(character) { position += 1 }
        return String(characters[start..<position])
    }

    private mutating func scanIdentifier() throws -> Token {
        let name = scan(while: \.isIdentifierLetter).lowercased()
        switch name {
        case "pi", "π": return .constant(.pi)
        case "e": return .constant(.e)
        case "mod": return .modulo
        default:
            guard let function = MathFunction(rawValue: name) else {
                throw CalculatorError.unknownIdentifier(name)
            }
            return .function(function)
        }
    }

    // MARK: - Numbers

    private mutating func scanNumber() throws -> Decimal {
        let literal = scan { $0.isDigit || $0 == "." || $0 == "," }
        let mantissa = try Self.parseMantissa(literal)
        guard let exponent = scanExponent() else { return mantissa }
        guard let exponent = Int(exponent) else { throw CalculatorError.outOfRange }
        return try Arithmetic.multiply(mantissa, byPowerOfTen: exponent)
    }

    /// Consumes an exponent such as "e-3". Leaves the "e" of "2e" alone, which is Euler's number.
    private mutating func scanExponent() -> String? {
        guard peek() == "e" || peek() == "E" else { return nil }
        let hasSign = peek(ahead: 1) == "+" || peek(ahead: 1) == "-"
        guard peek(ahead: hasSign ? 2 : 1)?.isDigit == true else { return nil }
        let sign = peek(ahead: 1) == "-" ? "-" : ""
        position += hasSign ? 2 : 1
        return sign + scan(while: \.isDigit)
    }

    private static func parseMantissa(_ literal: String) throws -> Decimal {
        let parts = literal.split(separator: ".", omittingEmptySubsequences: false)
        let integer = parts.first ?? ""
        let fraction = parts.dropFirst().first ?? ""
        guard parts.count <= 2,
            !(integer.isEmpty && fraction.isEmpty),
            !fraction.contains(","),
            hasValidGrouping(integer),
            let value = Decimal(string: "0\(integer.filter(\.isDigit)).\(fraction)0")
        else { throw CalculatorError.malformedNumber(literal) }
        return try Arithmetic.checked(value)
    }

    /// Accepts "1234" and "1,234" but not "1,23" or "1234,567".
    static func hasValidGrouping(_ integer: Substring) -> Bool {
        let groups = integer.split(separator: ",", omittingEmptySubsequences: false)
        guard groups.count > 1, let first = groups.first else { return true }
        return (1...3).contains(first.count) && groups.dropFirst().allSatisfy { $0.count == 3 }
    }
}

extension Character {
    fileprivate var isDigit: Bool { ("0"..."9").contains(self) }

    fileprivate var isIdentifierLetter: Bool {
        isASCII && isLetter || self == "π"
    }
}
