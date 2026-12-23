import Foundation
import Testing

@testable import FastFireCore

struct CalculatorTests {
    private let calculator = Calculator()

    private func expect(
        _ expression: String,
        equals expected: String,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let expected = try #require(Decimal(string: expected))
        #expect(try calculator.evaluate(expression) == expected, sourceLocation: sourceLocation)
    }

    @Test(arguments: [
        ("1+2", "3"), ("1 - 2", "-1"), ("2+3*4", "14"), ("(2+3)*4", "20"), ("10/4", "2.5"),
        ("8/4/2", "1"), ("10-3-2", "5"), ("0.1+0.2", "0.3"), ("1/3*3", "1"), ("2/3*3", "2"),
        ("1-1/3*3", "0"), ("1/3+1/3+1/3-1", "0"), ("0*5", "0"), ("0/5", "0"),
        ("12345678901234567890+1", "12345678901234567891"),
        ("2^120-(2^120-1)", "1"), ("10^35-(10^35-1)", "1"),
    ])
    func arithmetic(expression: String, expected: String) throws {
        try expect(expression, equals: expected)
    }

    @Test(arguments: [
        ("2^10", "1024"), ("2^3^2", "512"), ("-2^2", "-4"), ("(-2)^2", "4"), ("2^-2", "0.25"),
        ("2^-1^2", "0.5"), ("4^0.5", "2"), ("4^-0.5", "0.5"), ("27^(1/3)", "3"), ("0^0", "1"),
        ("0^0.5", "0"), ("2*3^2", "18"), ("(2^0.5)^2", "2"),
        ("2^100", "1267650600228229401496703205376"),
        ("1^999999999999", "1"), ("(-1)^999999999999", "-1"),
    ])
    func powers(expression: String, expected: String) throws {
        try expect(expression, equals: expected)
    }

    @Test(arguments: [
        ("-5", "-5"), ("+5", "5"), ("--5", "5"), ("2*-3", "-6"), ("2--3", "5"), ("-(2+3)", "-5"),
    ])
    func unarySigns(expression: String, expected: String) throws {
        try expect(expression, equals: expected)
    }

    @Test(arguments: [
        ("20%", "0.2"), ("100+10%", "110"), ("100-10%", "90"), ("100+10%+10%", "121"),
        ("100*10%", "10"), ("50/10%", "500"), ("10%+10%", "0.2"), ("10%+10%+10%", "0.3"),
        ("100+-10%", "90"), ("100+5*10%", "100.5"), ("100+(10%)", "100.1"), ("2*50+10%", "110"),
        ("200%%", "0.02"), ("1+10%", "1.1"), ("(3+4)%", "0.07"),
    ])
    func percentages(expression: String, expected: String) throws {
        try expect(expression, equals: expected)
    }

    @Test(arguments: [
        ("10 mod 3", "1"), ("10mod3", "1"), ("-7 mod 3", "2"), ("7 mod -3", "-2"),
        ("5.5 mod 2", "1.5"), ("6 MOD 3", "0"),
    ])
    func modulo(expression: String, expected: String) throws {
        try expect(expression, equals: expected)
    }

    @Test(arguments: [
        ("2(3+4)", "14"), ("(1+2)(3+4)", "21"), ("2sqrt(9)", "6"), ("6/2(3)", "9"),
        ("2(3)^2", "18"), ("2pi/pi", "2"), ("2e/e", "2"), ("50%(10)", "5"),
    ])
    func implicitMultiplication(expression: String, expected: String) throws {
        try expect(expression, equals: expected)
    }

    @Test(arguments: [
        ("sqrt(144)", "12"), ("sqrt(0)", "0"), ("sqrt(0.01)", "0.1"), ("sqrt(2)^2", "2"),
        ("sqrt(2)^2-2", "0"), ("abs(-3)", "3"), ("abs(3)", "3"), ("round(2.5)", "3"),
        ("round(-2.5)", "-3"), ("round(2.4)", "2"), ("floor(-1.2)", "-2"), ("floor(1/3*3)", "1"),
        ("ceil(1.2)", "2"), ("ceil(-1.2)", "-1"), ("sin(0)", "0"), ("sin(pi)", "0"),
        ("sin(pi/6)", "0.5"), ("sin(1000000pi)", "0"), ("sin(-pi/2)", "-1"), ("cos(pi)", "-1"),
        ("cos(pi/2)", "0"), ("cos(pi/3)", "0.5"), ("tan(pi/4)", "1"), ("tan(pi)", "0"),
        ("ln(e)", "1"), ("ln(e^2)", "2"), ("ln(1)", "0"), ("log(1000)", "3"), ("log(0.01)", "-2"),
        ("SQRT(4)", "2"), ("sqrt (4)", "2"), ("abs(floor(-1.5))", "2"),
        ("sin(1)", "0.841470984807897"),
    ])
    func functions(expression: String, expected: String) throws {
        try expect(expression, equals: expected)
    }

    @Test(arguments: ["pi", "PI", "π"])
    func pi(expression: String) throws {
        try expect(expression, equals: "3.14159265358979323846264338328")
    }

    @Test func eulersNumber() throws {
        try expect("e", equals: "2.71828182845904523536028747135")
    }

    @Test(arguments: [
        ("=1+1", "2"), ("1+1=", "2"), (" = 1+1 = ", "2"), ("（1＋２）×3", "9"), ("8÷2−1", "3"),
        ("１０％", "0.1"), ("3。5*2", "7"), ("2……3", "8"), ("1，234＋1", "1235"), ("1\u{3000}+\u{3000}1＝", "2"),
    ])
    func toleratedInput(expression: String, expected: String) throws {
        try expect(expression, equals: expected)
    }

    @Test(arguments: [
        ("", CalculatorError.emptyExpression), ("  ", .emptyExpression), ("=", .emptyExpression),
        ("()", .unexpectedToken), ("1+", .unexpectedEnd), ("(1+2", .unexpectedEnd),
        ("sqrt", .unexpectedEnd), ("sqrt 4", .unexpectedToken), ("1+2)", .unexpectedToken),
        ("1 2", .unexpectedToken), ("*2", .unexpectedToken), ("10%3", .unexpectedToken),
        ("1+1=2", .unexpectedCharacter("=")), ("1$", .unexpectedCharacter("$")),
        ("2048-game", .unknownIdentifier("game")), ("1.2.3", .malformedNumber("1.2.3")),
        ("1/0", .divisionByZero), ("1 mod 0", .divisionByZero), ("0^-1", .divisionByZero),
        ("0^-0.5", .divisionByZero), ("1/(1-1/3*3)", .divisionByZero),
        ("sqrt(-1)", .undefined), ("ln(0)", .undefined), ("log(-1)", .undefined),
        ("(-8)^0.5", .undefined), ("tan(pi/2)", .undefined),
    ])
    func invalidExpressions(expression: String, error: CalculatorError) {
        #expect(throws: error) { try calculator.evaluate(expression) }
    }

    @Test(arguments: [
        "10^126", "10^999999999", "10^-999999999", "9^9^9^9", "2^10^30", "1e999", "1e-999",
        "1e99999999999999999999", "10^100*10^100", "10^-60*10^-60", "10^-60/10^60",
        "10^60/10^-70", "(1/3)^1000", "10^200.5", "10^-400.5", "10^40 mod 3", "sin(10^60)",
    ])
    func outOfRange(expression: String) {
        #expect(throws: CalculatorError.outOfRange) { try calculator.evaluate(expression) }
    }

    @Test(arguments: [
        String(repeating: "(", count: 400) + "1" + String(repeating: ")", count: 400),
        String(repeating: "-", count: 900) + "1",
        String(repeating: "1^", count: 400) + "1",
        String(repeating: "abs(", count: 100) + "1" + String(repeating: ")", count: 100),
    ])
    func deepNesting(expression: String) {
        #expect(throws: CalculatorError.nestingTooDeep) { try calculator.evaluate(expression) }
    }

    @Test func moderateNestingIsAllowed() throws {
        let expression = String(repeating: "(", count: 60) + "1" + String(repeating: ")", count: 60)
        try expect(expression, equals: "1")
    }

    @Test func rejectsVeryLongInput() {
        let expression = String(repeating: "1+", count: 100_000) + "1"
        #expect(throws: CalculatorError.expressionTooLong) { try calculator.evaluate(expression) }
    }

    @Test(arguments: [
        ("1+1", true), ("20%", true), ("sqrt(4)", true), ("pi", true), ("2e", true),
        ("42", false), ("-42", false), ("(42)", false), ("1e5", false), ("e", false), ("-e", false),
    ])
    func recognizesCalculations(expression: String, isCalculation: Bool) throws {
        #expect(try calculator.evaluation(of: expression).isCalculation == isCalculation)
    }
}
