/// Every live row at one moment: what a copy carries, and what a Restore replaces.
public struct Ledger: Equatable, Sendable {
    /// In the order they were created; on a tie, the lower id first.
    public let accounts: [Account]
    /// In the order they were created; on a tie, the lower id first.
    public let categories: [LedgerCategory]
    /// Latest first; on a tie, the lower id. So are the Loans and the Payments.
    public let movements: [Movement]
    public let loans: [Loan]
    public let payments: [Payment]
    /// In order of Month.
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
        self.movements = movements.sorted { ($1.occurredAt, $0.id.rawValue) < ($0.occurredAt, $1.id.rawValue) }
        self.loans = loans.sorted { ($1.lentAt, $0.id) < ($0.lentAt, $1.id) }
        self.payments = payments.sorted { ($1.paidAt, $0.id) < ($0.paidAt, $1.id) }
        self.monthlyLimits = monthlyLimits.sorted { $0.month < $1.month }
    }
}
