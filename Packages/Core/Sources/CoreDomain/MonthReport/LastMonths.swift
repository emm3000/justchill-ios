/// One of the last Months.
public struct PastMonth: Equatable, Sendable {
    public let month: Month
    public let spend: Amount
    public let limit: Amount?

    /// What is written under its bar.
    public var wholeSoles: Int64 {
        // Not `(cents + 50) / 100`, which does not fit for the largest Amounts.
        let (soles, cents) = spend.cents.quotientAndRemainder(dividingBy: Amount.centsPerSol)
        return cents < 50 ? soles : soles + 1
    }
}

/// What stands beside the title of the last Months about their limits.
public enum LimitCaption: Equatable, Sendable {
    /// The Month shown has none, and another had.
    case pointsOnly
    /// The Month shown has one, and no other has a different one.
    case everyMonth(Amount)
    /// The Month shown has one, and another was different.
    case shownMonth(Amount)
}

public struct LastMonths: Equatable, Sendable {
    /// Oldest first. The last one is the Month shown.
    public let months: [PastMonth]
    public let limitCaption: LimitCaption?
}

extension Month {
    private static let monthsInReport = 6

    /// The six Months that end in this one, oldest first.
    public var lastMonths: [Month] {
        Array(sequence(first: self) { $0.previous }.prefix(Month.monthsInReport).reversed())
    }
}

extension LastMonths {
    private static let fewestMonths = 2

    /// The Months up to `shown`, from the one of `first`. Nil when there are not two or nothing was spent in them.
    /// `movements` are the ones whose Spends count, and `first` is the day of the first Movement of the ledger.
    init?(upTo shown: Month, movements: [Movement], since first: Day, limitChanges: [MonthlyLimitChange]) {
        let months = shown.lastMonths.filter { $0 >= first.month }.map { month in
            PastMonth(
                month: month,
                spend: movements.filter { $0.occurredAt.month == month }.total(of: .spend),
                limit: limitChanges.limit(for: month)
            )
        }
        guard months.count >= LastMonths.fewestMonths, months.contains(where: { $0.spend > .zero }) else {
            return nil
        }
        self.months = months
        limitCaption = LimitCaption(months)
    }
}

extension LimitCaption {
    /// The last of `months` is the one shown.
    fileprivate init?(_ months: [PastMonth]) {
        let limits = months.compactMap(\.limit)
        guard !limits.isEmpty else { return nil }
        guard let shown = months.last?.limit else {
            self = .pointsOnly
            return
        }
        self = limits.allSatisfy { $0 == shown } ? .everyMonth(shown) : .shownMonth(shown)
    }
}
