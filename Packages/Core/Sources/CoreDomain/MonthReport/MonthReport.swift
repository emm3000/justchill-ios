/// The figures of one Month. All come from one reading, so they add up. `docs/product/report.md`.
public struct MonthReport: Equatable, Sendable {
    public let month: Month
    public let isCurrent: Bool
    /// Nothing is noted in the Month, neither a Spend nor an Income.
    public let isEmpty: Bool
    public let spend: Amount
    public let comparison: MonthlyComparison?
    /// Nil when the Month has no Income.
    public let income: MonthIncome?
    public let closing: ClosingSentence?
    public let categories: [CategorySpending]
    public let lastMonths: LastMonths?
    public let accounts: [AccountSpending]

    /// Nil when nothing was ever noted.
    public init?(_ ledger: MonthReportLedger, today: Day) {
        guard let answer = ledger.monthLedger.answer(on: today) else { return nil }
        let listed = ledger.monthLedger.listed
        let spends = listed.filter { $0.movement.type == .spend }
        month = ledger.month
        isCurrent = ledger.month == today.month
        isEmpty = listed.isEmpty
        spend = answer.spend
        comparison = answer.comparison(of: ledger.month, today: today)
        income = answer.income
        closing = answer.isClosed ? answer.income.map { ClosingSentence($0, spend: answer.spend) } : nil
        categories = [CategorySpending](of: spends)
        lastMonths = ledger.monthLedger.span.flatMap { span in
            LastMonths(
                upTo: ledger.month, movements: ledger.movements, since: span.first, limitChanges: ledger.limitChanges)
        }
        accounts = [AccountSpending](of: spends, liveAccountIDs: ledger.liveAccountIDs)
    }
}

extension MonthAnswer {
    /// Resumen says only the comparison of the sentence, and nothing of a Month after the current one.
    func comparison(of month: Month, today: Day) -> MonthlyComparison? {
        guard month <= today.month, case .compared(let comparison) = sentence else { return nil }
        return comparison
    }
}
