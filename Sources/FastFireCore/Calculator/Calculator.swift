import Foundation

public enum CalculatorError: Error, Equatable {
    case emptyExpression
    case expressionTooLong
    case nestingTooDeep
    case unexpectedCharacter(Character)
    case unknownIdentifier(String)
    case malformedNumber(String)
    case unexpectedToken
    case unexpectedEnd
    case divisionByZero
    /// No real result, such as `sqrt(-1)` or `ln(0)`.
    case undefined
    /// Too large or too small to be represented.
    case outOfRange
}

/// Evaluates arithmetic expressions as typed by a person.
public struct Calculator: Sendable {
    struct Evaluation: Equatable {
        let value: Decimal
        /// False when the input merely restates a value, such as "42", "-(5)" or "e".
        let isCalculation: Bool
    }

    private static let maximumLength = 1_000

    public init() {}

    public func evaluate(_ expression: String) throws -> Decimal {
        try evaluation(of: expression).value
    }

    func evaluation(of expression: String) throws -> Evaluation {
        guard expression.utf8.count <= Self.maximumLength else {
            throw CalculatorError.expressionTooLong
        }
        var tokenizer = Tokenizer(expression)
        var parser = Parser(tokens: try tokenizer.tokenize())
        let value = try parser.parse()
        return Evaluation(
            value: value.roundingFraction(toSignificantDigits: 30),
            isCalculation: parser.isCalculation
        )
    }
}
