public struct MonthLine: Equatable, Sendable {
    public enum Reference: Equatable, Sendable {
        case limit(Amount)
        case monthBefore([Amount])
    }

    public let month: Month
    public let runningSpend: [Amount]
    public let reference: Reference?
    public let isClosed: Bool
    public let isFirstDay: Bool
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

    public var spentWhereItEnds: Amount {
        runningSpend.last ?? .zero
    }

    public var top: Amount {
        let referenceTop =
            switch reference {
            case .limit(let limit): limit
            case .monthBefore(let runningSpend): runningSpend.last ?? .zero
            case nil: Amount.zero
            }
        if isFirstDay, spentWhereItEnds >= referenceTop { return spentWhereItEnds + spentWhereItEnds }
        return max(spentWhereItEnds, referenceTop)
    }
}

extension MonthLedger {
    public func line(on today: Day) -> MonthLine? {
        guard let span, let answer = answer(on: today) else { return nil }
        return MonthLine(
            of: month, movements: comparedMovements, answer: answer, ledger: span, limit: limit, today: today)
    }
}

extension Month {
    fileprivate func lastDayDrawn(on today: Day) -> Int {
        if isClosed(on: today) { return length }
        return self == today.month ? today.number : 0
    }
}
