public struct MonthReport: Equatable, Sendable {
    public let month: Month
    public let isCurrent: Bool
    public let isEmpty: Bool
    public let spend: Amount
    public let comparison: MonthlyComparison?
    public let income: MonthIncome?
    public let closing: ClosingSentence?
    public let categories: [CategorySpending]
    public let lastMonths: LastMonths?
    public let accounts: [AccountSpending]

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
                upTo: ledger.month, movements: ledger.movements, since: span.first,
                limitChanges: ledger.monthLedger.limitChanges)
        }
        accounts = [AccountSpending](of: spends, liveAccountIDs: ledger.liveAccountIDs)
    }
}

extension MonthAnswer {
    func comparison(of month: Month, today: Day) -> MonthlyComparison? {
        month <= today.month ? comparison : nil
    }
}
