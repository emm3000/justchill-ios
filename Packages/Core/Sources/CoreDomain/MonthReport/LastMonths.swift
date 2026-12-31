public struct PastMonth: Equatable, Sendable {
    public let month: Month
    public let spend: Amount
    public let limit: Amount?

    public var wholeSoles: Int64 {
        // Not `(cents + 50) / 100`, which does not fit for the largest Amounts.
        let (soles, cents) = spend.cents.quotientAndRemainder(dividingBy: Amount.centsPerSol)
        return cents < 50 ? soles : soles + 1
    }
}

public enum LimitCaption: Equatable, Sendable {
    case pointsOnly
    case everyMonth(Amount)
    case shownMonth(Amount)
}

public struct LastMonths: Equatable, Sendable {
    public let months: [PastMonth]
    public let limitCaption: LimitCaption?
}

extension Month {
    private static let monthsInReport = 6

    public var lastMonths: [Month] {
        Array(sequence(first: self) { $0.previous }.prefix(Month.monthsInReport).reversed())
    }
}

extension LastMonths {
    private static let fewestMonths = 2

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
