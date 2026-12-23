import Foundation

/// Recursive descent parser that evaluates while parsing.
///
///     sum      = product (("+" | "-") product)*
///     product  = unary (("*" | "/" | "mod") unary | power)*
///     unary    = ("+" | "-") unary | power
///     power    = postfix ("^" unary)?
///     postfix  = primary "%"*
///     primary  = number | constant | function "(" sum ")" | "(" sum ")"
struct Parser {
    private struct Operand {
        var value: Decimal
        /// Written as "10%", which makes "100 + 10%" relative to the left-hand side.
        var isPercentage = false
    }

    private static let maximumDepth = 64

    private let tokens: [Token]
    private var position = 0
    private var depth = 0
    /// Whether anything was computed, as opposed to a value just being restated.
    private(set) var isCalculation = false

    init(tokens: [Token]) {
        self.tokens = tokens
    }

    mutating func parse() throws -> Decimal {
        guard !tokens.isEmpty else { throw CalculatorError.emptyExpression }
        let result = try parseSum()
        guard peek() == nil else { throw CalculatorError.unexpectedToken }
        return result.value
    }

    // MARK: - Token access

    private func peek() -> Token? {
        position < tokens.count ? tokens[position] : nil
    }

    private mutating func consume(_ token: Token) -> Bool {
        guard peek() == token else { return false }
        position += 1
        return true
    }

    private mutating func expect(_ token: Token) throws {
        guard let next = peek() else { throw CalculatorError.unexpectedEnd }
        guard next == token else { throw CalculatorError.unexpectedToken }
        position += 1
    }

    // MARK: - Grammar

    private mutating func parseSum() throws -> Operand {
        var left = try parseProduct()
        while true {
            if consume(.plus) {
                left = try add(left, try parseProduct())
            } else if consume(.minus) {
                left = try add(left, negated(try parseProduct()))
            } else {
                return left
            }
        }
    }

    private mutating func parseProduct() throws -> Operand {
        var left = try parseUnary()
        while let token = peek() {
            switch token {
            case .times:
                position += 1
                left = try combine(left, try parseUnary(), Arithmetic.multiply)
            case .divide:
                position += 1
                left = try combine(left, try parseUnary(), Arithmetic.divide)
            case .modulo:
                position += 1
                left = try combine(left, try parseUnary(), Arithmetic.modulo)
            case .leftParenthesis, .constant, .function:
                left = try combine(left, try parsePower(), Arithmetic.multiply)
            default:
                return left
            }
        }
        return left
    }

    /// Every recursive path passes through here, so this is where nesting is limited.
    private mutating func parseUnary() throws -> Operand {
        depth += 1
        defer { depth -= 1 }
        guard depth <= Self.maximumDepth else { throw CalculatorError.nestingTooDeep }

        if consume(.plus) { return try parseUnary() }
        if consume(.minus) { return negated(try parseUnary()) }
        return try parsePower()
    }

    private mutating func parsePower() throws -> Operand {
        let base = try parsePostfix()
        guard consume(.power) else { return base }
        return try combine(base, try parseUnary(), Arithmetic.power)
    }

    private mutating func parsePostfix() throws -> Operand {
        var operand = Operand(value: try parsePrimary())
        while consume(.percent) {
            isCalculation = true
            operand = Operand(value: try Arithmetic.divide(operand.value, 100), isPercentage: true)
        }
        return operand
    }

    private mutating func parsePrimary() throws -> Decimal {
        guard let token = peek() else { throw CalculatorError.unexpectedEnd }
        switch token {
        case .number(let value):
            position += 1
            return value
        case .constant(let constant):
            position += 1
            // A lone "e" is far more likely the start of a word than a calculation.
            if constant == .pi { isCalculation = true }
            return constant.value
        case .function(let function):
            position += 1
            isCalculation = true
            return try function.apply(to: try parseParenthesized())
        case .leftParenthesis:
            return try parseParenthesized()
        default:
            throw CalculatorError.unexpectedToken
        }
    }

    private mutating func parseParenthesized() throws -> Decimal {
        try expect(.leftParenthesis)
        let inner = try parseSum()
        try expect(.rightParenthesis)
        return inner.value
    }

    // MARK: - Evaluation

    private mutating func combine(
        _ left: Operand,
        _ right: Operand,
        _ operation: (Decimal, Decimal) throws -> Decimal
    ) throws -> Operand {
        isCalculation = true
        return Operand(value: try operation(left.value, right.value))
    }

    private mutating func add(_ left: Operand, _ right: Operand) throws -> Operand {
        isCalculation = true
        let isRelative = right.isPercentage && !left.isPercentage
        let addend = isRelative ? try Arithmetic.multiply(left.value, right.value) : right.value
        return Operand(
            value: try Arithmetic.add(left.value, addend),
            isPercentage: left.isPercentage && right.isPercentage
        )
    }

    private func negated(_ operand: Operand) -> Operand {
        Operand(value: -operand.value, isPercentage: operand.isPercentage)
    }
}
