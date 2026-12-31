extension [Movement] {
    /// What was spent up to each day, from the first of the Month to `lastDay`.
    func runningSpend(in month: Month, upTo lastDay: Int) -> [Amount] {
        let spends = filter { $0.type == .spend && $0.occurredAt.month == month }
        var spent = Amount.zero
        return (0..<lastDay).map { index in
            spent = spends.filter { $0.occurredAt.day == index + 1 }.reduce(spent) { $0 + $1.amount }
            return spent
        }
    }

    /// The one of the Month before `month`, on no more days than `month` has. Beside a closed Month its last point
    /// carries all it spent. Nil when it spent nothing on those days.
    func runningSpend(before month: Month, isClosed: Bool) -> [Amount]? {
        let before = month.previous
        let whole = runningSpend(in: before, upTo: before.length)
        var drawn = [Amount](whole.prefix(month.length))
        if isClosed, let spent = whole.last { drawn[drawn.count - 1] = spent }
        guard let last = drawn.last, last > .zero else { return nil }
        return drawn
    }
}
