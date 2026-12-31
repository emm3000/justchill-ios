public enum MonthSentence: Equatable, Sendable {
    case compared(MonthlyComparison)
    case countingSince(Day)
    case soFar
    case noSentence
    case spentOfLimit(Amount)
    case lastDay
    case eachDay(Amount)
    case comparedToLimit(MonthlyComparison, limit: Amount)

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

extension Month {
    fileprivate func daysLeft(from today: Day) -> Int {
        today.month == self ? length - today.number + 1 : length
    }
}
