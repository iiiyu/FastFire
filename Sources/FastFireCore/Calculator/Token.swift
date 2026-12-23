import Foundation

enum Token: Equatable {
    case number(Decimal)
    case constant(Constant)
    case function(MathFunction)
    case plus
    case minus
    case times
    case divide
    case modulo
    case power
    case percent
    case leftParenthesis
    case rightParenthesis
}

enum Constant: Equatable {
    case pi
    case e

    var value: Decimal {
        switch self {
        case .pi: .pi
        case .e: Self.eulersNumber
        }
    }

    /// Assembled from integers because a floating-point literal would only keep 17 digits.
    private static let eulersNumber =
        Decimal(sign: .plus, exponent: -18, significand: Decimal(2_718_281_828_459_045_235 as UInt64))
        + Decimal(sign: .plus, exponent: -37, significand: Decimal(3_602_874_713_526_624_977 as UInt64))
}
