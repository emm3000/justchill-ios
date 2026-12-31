/// What the delete of a Loan marked, to say it and to bring it back.
public struct DeletedLoan: Hashable, Sendable {
    /// As it was, with only the Payments that were deleted with it.
    public let loan: LoanWithPayments
    public let version: LedgerVersion

    public init(loan: LoanWithPayments, version: LedgerVersion) {
        self.loan = loan
        self.version = version
    }
}
