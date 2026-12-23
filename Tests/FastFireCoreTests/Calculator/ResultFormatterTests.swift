import Foundation
import Testing

@testable import FastFireCore

struct ResultFormatterTests {
    @Test(arguments: [
        ("0", "0", "0"), ("5", "5", "5"), ("999", "999", "999"), ("1000", "1000", "1,000"),
        ("1234.5", "1234.5", "1,234.5"), ("-1234567.891", "-1234567.891", "-1,234,567.891"),
        ("-123", "-123", "-123"), ("0.00012345", "0.00012345", "0.00012345"),
        ("0.33333333333333333333", "0.333333333333333", "0.333333333333333"),
        ("12345678901234567890", "12345678901234567890", "12,345,678,901,234,567,890"),
        ("1e50", "1e50", "1e50"), ("-1.25e50", "-1.25e50", "-1.25e50"), ("2.5e-20", "2.5e-20", "2.5e-20"),
    ])
    func formats(value: String, plain: String, grouped: String) throws {
        let value = try #require(Decimal(string: value))
        #expect(ResultFormatter.plain(value) == plain)
        #expect(ResultFormatter.grouped(value) == grouped)
    }

    @Test(arguments: [("", ""), ("1", "1"), ("123", "123"), ("1234", "1,234"), ("123456", "123,456")])
    func groupsThousands(digits: String, expected: String) {
        #expect(ResultFormatter.groupThousands(Substring(digits)) == expected)
    }

    @Test(arguments: ["2^100", "2^200", "1/3", "10^-30/7", "-1234567.5*1"])
    func plainOutputCanBeEvaluatedAgain(expression: String) throws {
        let calculator = Calculator()
        let plain = ResultFormatter.plain(try calculator.evaluate(expression))
        #expect(ResultFormatter.plain(try calculator.evaluate(plain)) == plain)
    }
}
