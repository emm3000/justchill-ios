public struct PersonLoans: Hashable, Sendable {
    public let person: Person
    public let direction: LoanDirection
    public let loans: [LoanWithPayments]

    public var balance: LoanBalance {
        loans.reduce(.zero) { $0 + $1.remaining }
    }

    public var totalDue: Amount {
        loans.reduce(.zero) { $0 + $1.loan.totalDue }
    }

    public var openSince: Day? {
        guard balance.open != nil else { return nil }
        return loans.first { $0.remaining.open != nil }.map { Day($0.loan.lentAt) }
    }

    public var finishedAt: OccurredAt? {
        guard balance.open == nil else { return nil }
        return loans.flatMap(\.payments).map(\.paidAt).max()
    }
}
