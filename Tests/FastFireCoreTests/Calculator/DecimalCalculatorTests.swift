import Foundation
import Testing

@testable import FastFireCore

struct DecimalCalculatorTests {
    private func decimal(_ string: String) throws -> Decimal {
        try #require(Decimal(string: string))
    }

    @Test(arguments: [("123", 3), ("100", 3), ("-1.5", 1), ("0.1", 0), ("0.01", -1), ("1e20", 21)])
    func magnitudeExponent(value: String, expected: Int) throws {
        #expect(try decimal(value).magnitudeExponent == expected)
    }

    @Test func magnitudeExponentIgnoresStorageForm() {
        #expect(Decimal(100).magnitudeExponent == 3)
        #expect((Decimal(50) * 2).magnitudeExponent == 3)
    }

    @Test(arguments: [("-120.5", "1205"), ("1000", "1"), ("0", "0")])
    func significantDigits(value: String, expected: String) throws {
        #expect(try decimal(value).significantDigits == expected)
    }

    @Test(arguments: [("123456", 3, "123000"), ("0.0012345", 2, "0.0012"), ("1.5", 9, "1.5")])
    func roundsToSignificantDigits(value: String, digits: Int, expected: String) throws {
        #expect(try decimal(value).rounded(toSignificantDigits: digits) == decimal(expected))
    }

    @Test(arguments: [("123456.7", 3, "123457"), ("1.2345", 3, "1.23")])
    func roundingFractionKeepsInteger(value: String, digits: Int, expected: String) throws {
        #expect(try decimal(value).roundingFraction(toSignificantDigits: digits) == decimal(expected))
    }

    @Test func approximatesDoubles() throws {
        #expect(try Decimal(approximating: 0.1 + 0.2) == decimal("0.3"))
        #expect(try Decimal(approximating: 1e-7) == decimal("0.0000001"))
        #expect(try Decimal(approximating: 0) == 0)
    }

    @Test(arguments: [Double.nan, .infinity, -.infinity, 1e200, 1e-200, .greatestFiniteMagnitude])
    func rejectsUnrepresentableDoubles(value: Double) {
        #expect(throws: CalculatorError.outOfRange) { try Decimal(approximating: value) }
    }

    @Test func checkedRejectsNaN() {
        #expect(throws: CalculatorError.outOfRange) { try Arithmetic.checked(.nan) }
    }
}
