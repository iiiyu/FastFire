import Foundation

/// Shows the result when the query is a calculation.
@MainActor
public final class CalculatorProvider: ResultProvider {
    private let calculator = Calculator()

    public init() {}

    public func results(for query: String) -> [SearchResult] {
        guard let evaluation = try? calculator.evaluation(of: query), evaluation.isCalculation else {
            return []
        }
        let expression = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return [
            SearchResult(
                id: "calculator",
                title: ResultFormatter.grouped(evaluation.value),
                subtitle: "\(expression) · Return to copy",
                icon: .symbol("equal.circle"),
                action: .copyText(ResultFormatter.plain(evaluation.value))
            )
        ]
    }
}
