extension LedgerSpan {
    public func monthsOffered(showing shown: Month, today: Day) -> [Month] {
        let earliest = min(first.month, shown, today.month)
        let latest = max(shown, today.month)
        return Array(sequence(first: earliest) { $0 < latest ? $0.next : nil })
    }
}
