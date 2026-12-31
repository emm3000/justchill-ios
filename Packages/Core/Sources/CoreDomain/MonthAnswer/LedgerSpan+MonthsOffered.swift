extension LedgerSpan {
    /// The Months a person can choose, oldest first, with the ones that hold nothing.
    /// The Month of the last Movement does not count: a later one never extends the list.
    public func monthsOffered(showing shown: Month, today: Day) -> [Month] {
        let earliest = min(first.month, shown, today.month)
        let latest = max(shown, today.month)
        return Array(sequence(first: earliest) { $0 < latest ? $0.next : nil })
    }
}
