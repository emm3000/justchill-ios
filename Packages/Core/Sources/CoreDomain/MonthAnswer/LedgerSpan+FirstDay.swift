extension LedgerSpan {
    func isAllDated(_ day: Day) -> Bool {
        first == day && last == day
    }
}
