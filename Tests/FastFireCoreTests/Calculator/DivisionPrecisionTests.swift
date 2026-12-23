import Foundation
import Testing
@testable import FastFireCore

/// Quotients far below 1, whose digits plain `Decimal` division loses.
struct DivisionPrecisionTests {
    @Test(arguments: [
        ("2^-100", "7.88860905221012e-31"), ("4/6456.689^5", "3.56459874874950e-19"),
        ("1/3", "0.333333333333333"), ("-1/8", "-0.125"), ("1000/8", "125"),
    ])
    func keepsSignificantDigits(expression: String, expected: String) throws {
        let value = try Calculator().evaluate(expression)
        #expect(value.rounded(toSignificantDigits: 15) == Decimal(string: expected))
    }

    @Test(arguments: [(3, "12500"), (0, "12.5"), (-3, "0.0125")])
    func shiftsTheDecimalPoint(places: Int, expected: String) throws {
        let value = try #require(Decimal(string: "12.5"))
        #expect(try value.shifted(by: places) == Decimal(string: expected))
    }

    @Test func rejectsHugeShifts() {
        #expect(throws: CalculatorError.outOfRange) { try Decimal(1).shifted(by: 100_000) }
    }
}
