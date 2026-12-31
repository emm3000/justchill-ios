extension LedgerSpan {
    /// Every Movement in the ledger is dated `day`.
    func isAllDated(_ day: Day) -> Bool {
        first == day && last == day
    }
}
