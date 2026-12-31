extension MonthlyComparison {
    /// The current Month up to today against the same days of the Month before, or a closed Month whole against whole.
    /// Nil when the ledger did not exist yet on those days.
    init?(of month: Month, movements: [Movement], ledger: LedgerSpan, today: Day) {
        // A shorter Month before has no day past its last one, so it counts whole.
        let lastDayCounted = month.isClosed(on: today) ? Month.longestLength : today.number
        let before = month.previous
        guard (ledger.first.month, ledger.first.number) <= (before, lastDayCounted) else { return nil }
        self.init(
            spend: movements.spend(in: month, upTo: lastDayCounted),
            against: movements.spend(in: before, upTo: lastDayCounted)
        )
    }
}

extension [Movement] {
    fileprivate func spend(in month: Month, upTo lastDay: Int) -> Amount {
        filter { $0.occurredAt.month == month && $0.occurredAt.day <= lastDay }.total(of: .spend)
    }
}
