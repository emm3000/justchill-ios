extension MonthlyComparison {
    init?(of month: Month, movements: [Movement], ledger: LedgerSpan, today: Day) {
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
