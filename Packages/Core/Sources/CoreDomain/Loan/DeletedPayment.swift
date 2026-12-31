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
