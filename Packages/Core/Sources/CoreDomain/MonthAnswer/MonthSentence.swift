/// What the answer says under its figure.
public enum MonthSentence: Equatable, Sendable {
    /// Against the Month before.
    case compared(MonthlyComparison)
    case countingSince(Day)
    case soFar
    case noSentence
    /// What was spent of the limit: when it is over, or when nothing worth saying is left for each day.
    case spentOfLimit(Amount)
    /// What is left is for today, the last day of the Month.
    case lastDay
    /// What can be spent on each day, from today to the last one of the Month.
    case eachDay(Amount)
    /// A closed Month against the limit it had.
    case comparedToLimit(MonthlyComparison, limit: Amount)

    /// With no limit.
    init(comparison: MonthlyComparison?, ledger: LedgerSpan, today: Day, isClosed: Bool) {
        if let comparison {
            self = .compared(comparison)
        } else if isClosed {
            self = .noSentence
        } else if ledger.isAllDated(today) {
            self = .countingSince(today)
        } else {
            self = .soFar
        }
    }

    /// With a limit, while the Month is not closed.
    init(_ leftToSpend: LeftToSpend, limit: Amount, of month: Month, ledger: LedgerSpan, today: Day) {
        guard case .left(let left) = leftToSpend else {
            self = .spentOfLimit(limit)
            return
        }
        let daysLeft = month.daysLeft(from: today)
        let eachDay = Amount(validCents: left.cents / Int64(daysLeft))
        if ledger.isAllDated(today) {
            self = .countingSince(today)
        } else if eachDay == .zero {
            self = .spentOfLimit(limit)
        } else if daysLeft == 1 {
            self = .lastDay
        } else {
            self = .eachDay(eachDay)
        }
    }
}

extension LedgerSpan {
    fileprivate func isAllDated(_ day: Day) -> Bool {
        first == day && last == day
    }
}

extension Month {
    /// With `today` in it. A Month still to come, which only a clock that was moved back shows, has all its days left.
    fileprivate func daysLeft(from today: Day) -> Int {
        today.month == self ? length - today.number + 1 : length
    }
}
