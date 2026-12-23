import Foundation

/// `Decimal` operations that throw instead of returning NaN or a wrong value.
enum Arithmetic {
    /// Narrower than what `Decimal` can store: near its limits, multiplication silently wraps the
    /// exponent around, turning a tiny product into a huge one.
    private static let magnitudes = -85...125

    static func checked(_ value: Decimal) throws -> Decimal {
        guard value.isFinite, value.isZero || magnitudes.contains(value.magnitudeExponent) else {
            throw CalculatorError.outOfRange
        }
        return value
    }

    static func add(_ left: Decimal, _ right: Decimal) throws -> Decimal {
        let sum = try checked(left + right)
        guard !left.isZero, !right.isZero, !sum.isZero else { return sum }
        // What is left of 1 - 1/3*3 is only the rounding error of the operands.
        // Integers have none.
        let isInteger = left.exponent >= 0 && right.exponent >= 0
        let isNoise = !isInteger && sum.magnitudeExponent < left.magnitudeExponent - 34
        return isNoise ? 0 : sum
    }

    static func multiply(_ left: Decimal, _ right: Decimal) throws -> Decimal {
        guard !left.isZero, !right.isZero else { return 0 }
        guard magnitudes.contains(left.magnitudeExponent + right.magnitudeExponent) else {
            throw CalculatorError.outOfRange
        }
        return try checked(left * right)
    }

    static func divide(_ left: Decimal, _ right: Decimal) throws -> Decimal {
        guard !right.isZero else { throw CalculatorError.divisionByZero }
        guard !left.isZero else { return 0 }
        let magnitude = left.magnitudeExponent - right.magnitudeExponent
        guard magnitudes.contains(magnitude) else { throw CalculatorError.outOfRange }
        // `Decimal` stops dividing after 38 decimal places, which loses the digits of small
        // quotients. So divide numbers between 0.1 and 1, and move the decimal point afterwards.
        let quotient = try left.shifted(by: -left.magnitudeExponent) / right.shifted(by: -right.magnitudeExponent)
        return try checked(quotient.shifted(by: magnitude))
    }

    /// The result takes the sign of the divisor, so `-7 mod 3` is 2.
    static func modulo(_ left: Decimal, _ right: Decimal) throws -> Decimal {
        let quotient = try divide(left, right)
        // Beyond this, the quotient has lost its units digit and the remainder is meaningless.
        guard quotient.isZero || quotient.magnitudeExponent < 38 else { throw CalculatorError.outOfRange }
        return try checked(left - quotient.rounded(scale: 0, .down) * right)
    }

    static func power(_ base: Decimal, _ exponent: Decimal) throws -> Decimal {
        if let integer = Int(exactly: exponent) { return try power(base, integer) }
        if base.isZero {
            guard exponent > 0 else { throw CalculatorError.divisionByZero }
            return 0
        }
        guard base > 0 else { throw CalculatorError.undefined }
        if exponent == Decimal(sign: .plus, exponent: -1, significand: 5) { return try squareRoot(base) }
        let result = pow(base.doubleValue, exponent.doubleValue)
        guard result > 0 else { throw CalculatorError.outOfRange }
        return try Decimal(approximating: result)
    }

    static func multiply(_ value: Decimal, byPowerOfTen exponent: Int) throws -> Decimal {
        guard !value.isZero else { return 0 }
        let factor = try power(10, Int(clamping: exponent.magnitude))
        return exponent < 0 ? try divide(value, factor) : try multiply(value, factor)
    }

    static func squareRoot(_ value: Decimal) throws -> Decimal {
        guard value >= 0 else { throw CalculatorError.undefined }
        guard !value.isZero else { return 0 }
        var root = try Decimal(approximating: value.doubleValue.squareRoot())
        // Each Newton step doubles the number of correct digits, so two exhaust `Decimal`.
        for _ in 0..<2 {
            root = try divide(try add(root, try divide(value, root)), 2)
        }
        return root
    }

    /// Exponentiation by squaring: at most 64 steps, however large the exponent.
    private static func power(_ base: Decimal, _ exponent: Int) throws -> Decimal {
        guard exponent >= 0 || !base.isZero else { throw CalculatorError.divisionByZero }
        var result: Decimal = 1
        var factor = base
        var remaining = exponent.magnitude
        while remaining > 0 {
            if remaining & 1 == 1 { result = try multiply(result, factor) }
            remaining >>= 1
            if remaining > 0 { factor = try multiply(factor, factor) }
        }
        return exponent < 0 ? try divide(1, result) : result
    }
}

extension Int {
    fileprivate init?(exactly value: Decimal) {
        guard value.rounded(scale: 0, .plain) == value else { return nil }
        self.init(value.description)
    }
}
