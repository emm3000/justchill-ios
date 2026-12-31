/// How one Month is going: what was spent, and what to say about it.
public struct MonthAnswer: Equatable, Sendable {
    public let spend: Amount
    public let sentence: MonthSentence
    public let isClosed: Bool
    public let income: MonthIncome?

    public init(of month: Month, movements: [Movement], ledger: LedgerSpan, today: Day) {
        let inMonth = movements.filter { $0.occurredAt.month == month }
        spend = inMonth.total(of: .spend)
        income = MonthIncome(inMonth)
        isClosed = month.isClosed(on: today)
        sentence = MonthSentence(of: month, movements: movements, ledger: ledger, today: today, isClosed: isClosed)
    }
}
