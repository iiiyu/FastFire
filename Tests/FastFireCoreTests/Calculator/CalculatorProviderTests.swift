import Testing

@testable import FastFireCore

@MainActor
struct CalculatorProviderTests {
    private let provider = CalculatorProvider()

    @Test func result() {
        #expect(
            provider.results(for: " 1,234 + 0.5 ") == [
                SearchResult(
                    id: "calculator",
                    title: "1,234.5",
                    subtitle: "1,234 + 0.5 · Return to copy",
                    icon: .symbol("equal.circle"),
                    action: .copyText("1234.5")
                )
            ])
    }

    @Test(arguments: ["1+1", "2pi", "pi", "20%", "sqrt(2)", "(1+2)*3=", "2024-01-01"])
    func showsCalculations(query: String) {
        #expect(provider.results(for: query).count == 1)
    }

    @Test(arguments: [
        "", " ", "42", "1,234", "-5", "(5)", "=5", "e", "E", "1Password", "log", "Xcode", "7-Zip",
        "2048-game", "mod", "sin", "e-mail", "C++", "1.2.3", "1+", "2*(3", "1/0", "sqrt(-1)", "1 2",
        "Pixelmator Pro", "微信", "=", "+", "-", "10^999", "🔥",
    ])
    func hidesEverythingElse(query: String) {
        #expect(provider.results(for: query).isEmpty)
    }

    @Test func hugeExponentsStayFast() {
        let slowest = String(repeating: "1.0000001^999999999+", count: 48) + "1"
        let duration = ContinuousClock().measure { _ = provider.results(for: slowest) }
        // Generous, as debug builds on a busy machine are slow; this guards against blow-ups.
        #expect(duration < .seconds(2))
    }
}
