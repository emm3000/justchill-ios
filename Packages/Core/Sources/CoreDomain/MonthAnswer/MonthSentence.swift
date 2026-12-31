/// What the answer says under its figure.
public enum MonthSentence: Equatable, Sendable {
    case compared(MonthlyComparison)
    case countingSince(Day)
    case soFar
    case noSentence

    init(of month: Month, movements: [Movement], ledger: LedgerSpan, today: Day, isClosed: Bool) {
        // A shorter Month before has no day past its last one, so it counts whole.
        let lastDayCounted = isClosed ? Month.longestLength : today.number
        let before = month.previous
        if (ledger.first.month, ledger.first.number) <= (before, lastDayCounted) {
            self = .compared(
                MonthlyComparison(
                    spend: movements.spend(in: month, upTo: lastDayCounted),
                    before: movements.spend(in: before, upTo: lastDayCounted)
                ))
        } else if isClosed {
            self = .noSentence
        } else if ledger.first == today, ledger.last == today {
            self = .countingSince(today)
        } else {
            self = .soFar
        }
    }
}

extension [Movement] {
    fileprivate func spend(in month: Month, upTo lastDay: Int) -> Amount {
        filter { $0.occurredAt.month == month && $0.occurredAt.day <= lastDay }.total(of: .spend)
    }
}
