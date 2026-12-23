import Foundation

/// A function callable by its raw value.
enum MathFunction: String, CaseIterable {
    case sqrt, abs, round, floor, ceil, sin, cos, tan, ln, log

    func apply(to argument: Decimal) throws -> Decimal {
        switch self {
        case .sqrt: try Arithmetic.squareRoot(argument)
        case .abs: argument.magnitude
        case .round: Self.cleaned(argument).rounded(scale: 0, .plain)
        case .floor: Self.cleaned(argument).rounded(scale: 0, .down)
        case .ceil: Self.cleaned(argument).rounded(scale: 0, .up)
        case .sin: try Self.trigonometric(argument, Foundation.sin)
        case .cos: try Self.trigonometric(argument, Foundation.cos)
        case .tan: try Self.tangent(argument)
        case .ln: try Self.logarithm(argument, Foundation.log)
        case .log: try Self.logarithm(argument, Foundation.log10)
        }
    }

    /// Without this, `floor(1/3*3)` would be 0.
    private static func cleaned(_ value: Decimal) -> Decimal {
        value.roundingFraction(toSignificantDigits: 30)
    }

    private static func logarithm(
        _ argument: Decimal,
        _ function: (Double) -> Double
    ) throws -> Decimal {
        guard argument > 0 else { throw CalculatorError.undefined }
        return try Decimal(approximating: function(argument.doubleValue))
    }

    private static func tangent(_ argument: Decimal) throws -> Decimal {
        let cosine = try trigonometric(argument, Foundation.cos)
        guard !cosine.isZero else { throw CalculatorError.undefined }
        return try trigonometric(argument, Foundation.tan)
    }

    private static func trigonometric(
        _ angle: Decimal,
        _ function: (Double) -> Double
    ) throws -> Decimal {
        // Reducing in `Decimal` keeps large multiples of pi exact, where `Double` would drift.
        let reduced = try Arithmetic.modulo(angle, 2 * .pi)
        let result = try Decimal(approximating: function(reduced.doubleValue))
        // Near a zero of the function, the error is absolute rather than relative.
        return result.rounded(scale: 15, .plain)
    }
}
