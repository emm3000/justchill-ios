/// How one Month is going: what was spent, and what to say about it.
public struct MonthAnswer: Equatable, Sendable {
    public let spend: Amount
    /// Only in a Month with a limit that is not closed.
    public let leftToSpend: LeftToSpend?
    public let sentence: MonthSentence
    /// Against the Month before, also when the sentence is about the limit. Nil when the ledger is too young.
    public let comparison: MonthlyComparison?
    public let isClosed: Bool
    public let income: MonthIncome?

    public init(of month: Month, movements: [Movement], ledger: LedgerSpan, limit: Amount?, today: Day) {
        let inMonth = movements.filter { $0.occurredAt.month == month }
        spend = inMonth.total(of: .spend)
        income = MonthIncome(inMonth)
        isClosed = month.isClosed(on: today)
        comparison = MonthlyComparison(of: month, movements: movements, ledger: ledger, today: today)
        guard let limit else {
            leftToSpend = nil
            sentence = MonthSentence(comparison: comparison, ledger: ledger, today: today, isClosed: isClosed)
            return
        }
        guard !isClosed else {
            leftToSpend = nil
            sentence = .comparedToLimit(MonthlyComparison(spend: spend, against: limit), limit: limit)
            return
        }
        let leftToSpend = LeftToSpend(limit: limit, spend: spend)
        self.leftToSpend = leftToSpend
        sentence = MonthSentence(leftToSpend, limit: limit, of: month, ledger: ledger, today: today)
    }
}
