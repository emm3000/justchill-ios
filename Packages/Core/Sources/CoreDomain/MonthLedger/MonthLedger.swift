public struct MonthLedger: Equatable, Sendable {
    public let month: Month
    public let listed: [ListedMovement]
    public let movementsOfMonthBefore: [Movement]
    public let span: LedgerSpan?
    public let limitChanges: [MonthlyLimitChange]

    public init(
        month: Month,
        listed: [ListedMovement],
        movementsOfMonthBefore: [Movement],
        span: LedgerSpan?,
        limitChanges: [MonthlyLimitChange]
    ) {
        self.month = month
        self.listed = listed
        self.movementsOfMonthBefore = movementsOfMonthBefore
        self.span = span
        self.limitChanges = limitChanges
    }

    public var limit: Amount? {
        limitChanges.limit(for: month)
    }

    public var comparedMovements: [Movement] {
        listed.map(\.movement) + movementsOfMonthBefore
    }

    public func answer(on today: Day) -> MonthAnswer? {
        guard let span else { return nil }
        return MonthAnswer(of: month, movements: comparedMovements, ledger: span, limit: limit, today: today)
    }
}
