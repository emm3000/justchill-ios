extension Ledger {
    public func hasSameRows(as other: Ledger) -> Bool {
        Set(accounts) == Set(other.accounts)
            && Set(categories) == Set(other.categories)
            && Set(movements) == Set(other.movements)
            && Set(loans) == Set(other.loans)
            && Set(payments) == Set(other.payments)
            && Set(monthlyLimits) == Set(other.monthlyLimits)
    }
}
