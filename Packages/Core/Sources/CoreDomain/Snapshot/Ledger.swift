public struct Ledger: Equatable, Sendable {
    public let accounts: [Account]
    public let categories: [LedgerCategory]
    public let movements: [Movement]
    public let loans: [Loan]
    public let payments: [Payment]
    public let monthlyLimits: [MonthlyLimitChange]

    public init(
        accounts: [Account],
        categories: [LedgerCategory],
        movements: [Movement],
        loans: [Loan],
        payments: [Payment],
        monthlyLimits: [MonthlyLimitChange]
    ) {
        self.accounts = accounts
        self.categories = categories
        self.movements = movements.sorted { ($1.occurredAt, $0.id) < ($0.occurredAt, $1.id) }
        self.loans = loans.sorted { ($1.lentAt, $0.id) < ($0.lentAt, $1.id) }
        self.payments = payments.sorted { ($1.paidAt, $0.id) < ($0.paidAt, $1.id) }
        self.monthlyLimits = monthlyLimits.sorted { $0.month < $1.month }
    }
}
