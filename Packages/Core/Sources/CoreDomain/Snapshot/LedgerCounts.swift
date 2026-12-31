/// How many rows of each kind a ledger holds. A Restore answers with those that landed.
public struct LedgerCounts: Hashable, Sendable {
    public let accounts: Int
    public let categories: Int
    public let movements: Int
    public let loans: Int
    public let payments: Int
    public let monthlyLimits: Int

    public init(accounts: Int, categories: Int, movements: Int, loans: Int, payments: Int, monthlyLimits: Int) {
        self.accounts = accounts
        self.categories = categories
        self.movements = movements
        self.loans = loans
        self.payments = payments
        self.monthlyLimits = monthlyLimits
    }
}

extension Ledger {
    public var counts: LedgerCounts {
        LedgerCounts(
            accounts: accounts.count, categories: categories.count, movements: movements.count, loans: loans.count,
            payments: payments.count, monthlyLimits: monthlyLimits.count)
    }
}
