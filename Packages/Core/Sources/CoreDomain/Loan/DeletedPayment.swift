/// What the delete of a Payment marked, to say it and to bring it back.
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
