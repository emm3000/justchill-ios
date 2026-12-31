public struct DeletedLoan: Hashable, Sendable {
    public let loan: LoanWithPayments
    public let version: LedgerVersion

    public init(loan: LoanWithPayments, version: LedgerVersion) {
        self.loan = loan
        self.version = version
    }
}
