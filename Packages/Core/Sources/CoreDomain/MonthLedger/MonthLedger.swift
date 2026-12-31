/// What is read about a Month, all of it from the same moment.
public struct MonthLedger: Equatable, Sendable {
    public let month: Month
    /// The Month's Movements, in no order.
    public let listed: [ListedMovement]
    public let movementsOfMonthBefore: [Movement]
    /// Nil when nothing is noted: the ledger has no Movement at all.
    public let span: LedgerSpan?

    public init(month: Month, listed: [ListedMovement], movementsOfMonthBefore: [Movement], span: LedgerSpan?) {
        self.month = month
        self.listed = listed
        self.movementsOfMonthBefore = movementsOfMonthBefore
        self.span = span
    }

    /// Both Months together, which is what a `MonthAnswer` compares.
    public var comparedMovements: [Movement] {
        listed.map(\.movement) + movementsOfMonthBefore
    }

    /// Nil when nothing is noted: there is nothing to answer about.
    public func answer(on today: Day) -> MonthAnswer? {
        guard let span else { return nil }
        return MonthAnswer(of: month, movements: comparedMovements, ledger: span, today: today)
    }
}
