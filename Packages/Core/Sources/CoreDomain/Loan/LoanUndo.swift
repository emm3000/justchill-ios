/// Which writes the ledger has seen. Any write, also one of a Movement, gives another. It holds until the app closes.
public struct LedgerVersion: Hashable, Sendable {
    private let writes: Int

    public init(writes: Int) {
        self.writes = writes
    }
}

/// What a delete marked, to say it and to bring it back.
public struct DeletedLoan: Hashable, Sendable {
    /// As it was, with only the Payments that were deleted with it.
    public let loan: LoanWithPayments
    public let version: LedgerVersion

    public init(loan: LoanWithPayments, version: LedgerVersion) {
        self.loan = loan
        self.version = version
    }
}

public struct DeletedPayment: Hashable, Sendable {
    public let payment: Payment
    public let loan: Loan
    public let version: LedgerVersion

    public init(payment: Payment, loan: Loan, version: LedgerVersion) {
        self.payment = payment
        self.loan = loan
        self.version = version
    }
}
