/// Every Loan with one Person in one direction, paid ones included. There is always one at least.
public struct PersonLoans: Hashable, Sendable {
    /// The name shown, which can come from a Loan in the other direction.
    public let person: Person
    public let direction: LoanDirection
    /// Oldest first.
    public let loans: [LoanWithPayments]

    /// The Person balance.
    public var balance: LoanBalance {
        loans.reduce(.zero) { $0 + $1.remaining }
    }

    public var totalDue: Amount {
        loans.reduce(.zero) { $0 + $1.loan.totalDue }
    }

    /// The day of the oldest Loan with something left. Nil when the direction is paid.
    public var openSince: Day? {
        guard balance.open != nil else { return nil }
        return loans.first { $0.remaining.open != nil }.map { Day($0.loan.lentAt) }
    }

    /// When its last Payment was made. Nil with no Payment, or while something is left.
    public var finishedAt: OccurredAt? {
        guard balance.open == nil else { return nil }
        return loans.flatMap(\.payments).map(\.paidAt).max()
    }
}
