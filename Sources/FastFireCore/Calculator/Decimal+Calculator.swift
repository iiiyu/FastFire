import Foundation

extension Decimal {
    /// Digits of a `Double` result that can be trusted.
    private static let doublePrecision = 15

    /// Converts a floating-point result, rounding away its representation noise.
    init(approximating value: Double) throws {
        // `Decimal(string:)` rather than `Decimal(_: Double)`, which adds noise of its own.
        guard value.isFinite, let decimal = Decimal(string: value.description) else {
            throw CalculatorError.outOfRange
        }
        self = try Arithmetic.checked(decimal).rounded(toSignificantDigits: Self.doublePrecision)
    }

    var doubleValue: Double {
        Double(description) ?? .nan
    }

    /// The number of digits before the decimal point: 3 for 123, 0 for 0.1, -1 for 0.01.
    /// Meaningless for zero.
    var magnitudeExponent: Int {
        significand.description.count + exponent
    }

    /// The digits without sign, decimal point or trailing zeros.
    var significantDigits: String {
        var digits = significand.magnitude.description
        while digits.count > 1, digits.last == "0" { digits.removeLast() }
        return digits
    }

    /// Moves the decimal point `places` to the right.
    func shifted(by places: Int) throws -> Decimal {
        var source = self
        var result = Decimal()
        guard let places = Int16(exactly: places),
              NSDecimalMultiplyByPowerOf10(&result, &source, places, .plain) == .noError else {
            throw CalculatorError.outOfRange
        }
        return result
    }

    func rounded(scale: Int, _ mode: NSDecimalNumber.RoundingMode) -> Decimal {
        var source = self
        var result = Decimal()
        NSDecimalRound(&result, &source, scale, mode)
        return result
    }

    func rounded(toSignificantDigits count: Int) -> Decimal {
        rounded(limitingScaleTo: count - magnitudeExponent)
    }

    /// Like `rounded(toSignificantDigits:)`, but keeps all digits before the decimal point.
    func roundingFraction(toSignificantDigits count: Int) -> Decimal {
        rounded(limitingScaleTo: max(count - magnitudeExponent, 0))
    }

    /// Skips the rounding when there is nothing to round, as `NSDecimalRound` returns NaN for
    /// scales far beyond the digits present.
    private func rounded(limitingScaleTo scale: Int) -> Decimal {
        scale < -exponent ? rounded(scale: scale, .plain) : self
    }
}
