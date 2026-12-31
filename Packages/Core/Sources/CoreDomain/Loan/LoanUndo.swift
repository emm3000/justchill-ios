/// Tells whether anything in the ledger was written since a delete. `docs/product/undo.md`, "What is stored".
public struct LedgerVersion: Hashable, Sendable {
    private let rawValue: Int64

    public init(_ rawValue: Int64) {
        self.rawValue = rawValue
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
