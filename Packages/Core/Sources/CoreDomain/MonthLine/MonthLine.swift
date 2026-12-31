/// The Running spend of a Month and what it is held against. `docs/product/home.md`, "The month line".
public struct MonthLine: Equatable, Sendable {
    public enum Reference: Equatable, Sendable {
        case limit(Amount)
        /// The Running spend of the Month before, one for each of its days that is drawn.
        case monthBefore([Amount])
    }

    public let month: Month
    /// One for each day from the first to where the line ends: today, or the last day of a closed Month.
    public let runningSpend: [Amount]
    public let reference: Reference?
    public let isClosed: Bool
    /// While every Movement in the ledger is dated today, there is only the dot.
    public let isFirstDay: Bool
    /// The current Month went over its limit, also when only a Movement dated after today did it. A closed one does not
    /// ask for anything.
    public let needsAttention: Bool

    init(of month: Month, movements: [Movement], answer: MonthAnswer, ledger: LedgerSpan, limit: Amount?, today: Day) {
        self.month = month
        isClosed = answer.isClosed
        isFirstDay = month == today.month && ledger.isAllDated(today)
        runningSpend = movements.runningSpend(in: month, upTo: month.lastDayDrawn(on: today))
        if let limit {
            reference = .limit(limit)
            needsAttention = !isClosed && answer.spend > limit
        } else {
            reference = answer.comparison.flatMap { _ in
                movements.runningSpend(before: month, isClosed: answer.isClosed).map { .monthBefore($0) }
            }
            needsAttention = false
        }
    }

    /// What was spent up to where the line ends.
    public var spentWhereItEnds: Amount {
        runningSpend.last ?? .zero
    }

    /// The highest of what is drawn. Zero is the bottom.
    public var top: Amount {
        let referenceTop =
            switch reference {
            case .limit(let limit): limit
            case .monthBefore(let runningSpend): runningSpend.last ?? .zero
            case nil: Amount.zero
            }
        // The only dot of a first day would look like a full Month up there.
        if isFirstDay, spentWhereItEnds >= referenceTop { return spentWhereItEnds + spentWhereItEnds }
        return max(spentWhereItEnds, referenceTop)
    }
}

extension MonthLedger {
    /// Nil when nothing is noted: there is no line without a figure.
    public func line(on today: Day) -> MonthLine? {
        guard let span, let answer = answer(on: today) else { return nil }
        return MonthLine(
            of: month, movements: comparedMovements, answer: answer, ledger: span, limit: limit, today: today)
    }
}

extension Month {
    /// None in a Month still to come, which only a clock that was moved back shows.
    fileprivate func lastDayDrawn(on today: Day) -> Int {
        if isClosed(on: today) { return length }
        return self == today.month ? today.number : 0
    }
}
