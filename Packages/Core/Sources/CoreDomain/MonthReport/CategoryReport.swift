/// The figures of one Category in one Month, for its page.
public struct CategoryReport: Equatable, Sendable {
    public let month: Month
    public let isCurrent: Bool
    /// Nil for the Uncategorized Spends.
    public let category: Category?
    public let spend: Amount
    /// The one of its row in Resumen. Nil with nothing spent in it.
    public let share: Int?
    public let comparison: MonthlyComparison?
    public let lastMonths: LastMonths?
    /// Its Spends, in the order of the rows of Inicio.
    public let movements: [ListedMovement]

    /// Nil when the Category was deleted. With nothing noted left in the ledger there is still a page.
    public init?(of categoryID: CategoryID?, in ledger: MonthReportLedger, today: Day) {
        let category = ledger.categories.first { $0.id == categoryID }
        guard categoryID == nil || category != nil else { return nil }
        let filed = ledger.movements.filter { ledger.liveCategoryID(of: $0) == categoryID }
        let span = ledger.monthLedger.span
        let answer = span.map { MonthAnswer(of: ledger.month, movements: filed, ledger: $0, limit: nil, today: today) }
        let row = MonthReport(ledger, today: today)?.categories.first { $0.category?.id == categoryID }
        month = ledger.month
        isCurrent = ledger.month == today.month
        self.category = category
        spend = answer?.spend ?? .zero
        share = row?.percentage
        comparison = answer?.comparison(of: ledger.month, today: today)
        lastMonths = span.flatMap { span in
            LastMonths(upTo: ledger.month, movements: filed, since: span.first, limitChanges: [])
        }
        movements = ledger.monthLedger.listed
            .filter { $0.movement.type == .spend && $0.category?.id == categoryID }
            .days
            .flatMap(\.movements)
    }
}
