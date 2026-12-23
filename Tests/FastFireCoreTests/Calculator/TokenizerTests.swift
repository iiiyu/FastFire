import Foundation
import Testing

@testable import FastFireCore

struct TokenizerTests {
    private func tokens(_ expression: String) throws -> [Token] {
        var tokenizer = Tokenizer(expression)
        return try tokenizer.tokenize()
    }

    @Test func symbols() throws {
        #expect(
            try tokens("+-*/^%() mod") == [
                .plus, .minus, .times, .divide, .power, .percent,
                .leftParenthesis, .rightParenthesis, .modulo,
            ])
    }

    @Test(arguments: [
        ("0", "0"), ("007", "7"), (".5", "0.5"), ("5.", "5"), ("1.50", "1.5"), ("1,234", "1234"),
        ("1,234,567.89", "1234567.89"), ("2e3", "2000"), ("2E+3", "2000"), ("1.5e-3", "0.0015"),
        (".5e1", "5"), ("0e999", "0"),
    ])
    func numbers(literal: String, expected: String) throws {
        let value = try #require(Decimal(string: expected))
        #expect(try tokens(literal) == [.number(value)])
    }

    @Test(arguments: [".", "..5", "1.2.3", "1,23", "1234,567", "1,", "1.5,000", "1,,234"])
    func malformedNumbers(literal: String) {
        #expect(throws: CalculatorError.malformedNumber(literal)) { try tokens(literal) }
    }

    @Test func distinguishesExponentFromEulersNumber() throws {
        #expect(try tokens("2e") == [.number(2), .constant(.e)])
        #expect(try tokens("2e+") == [.number(2), .constant(.e), .plus])
        #expect(try tokens("2e+3") == [.number(2000)])
    }

    @Test(arguments: MathFunction.allCases)
    func functionNames(function: MathFunction) throws {
        #expect(try tokens(function.rawValue) == [.function(function)])
    }

    @Test(arguments: ["pie", "xcode", "é"])
    func unknownWords(word: String) {
        #expect(throws: CalculatorError.self) { try tokens(word) }
    }

    @Test(arguments: [
        ("×÷−–", "*/--"), ("（１＋２）", "(1+2)"), ("％＝＊／", "%=*/"), ("……", "^"), ("abc", "abc"),
    ])
    func normalization(input: String, expected: String) {
        #expect(Tokenizer.normalize(input) == expected)
    }

    @Test(arguments: [
        ("1234", true), ("1,234", true), ("12,345,678", true), ("", true),
        ("1,23", false), ("1234,567", false), (",123", false),
    ])
    func grouping(integer: String, isValid: Bool) {
        #expect(Tokenizer.hasValidGrouping(Substring(integer)) == isValid)
    }
}
