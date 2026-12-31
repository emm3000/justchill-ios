/// Money given back for one Loan. It is never an Income or a Spend (ADR 010).
public struct Payment: Hashable, Sendable {
    public let id: PaymentID
    public let loanID: LoanID
    public let amount: Amount
    public let method: PaymentMethod
    public let paidAt: OccurredAt
    public let note: String

    public init(
        id: PaymentID, loanID: LoanID, amount: Amount, method: PaymentMethod, paidAt: OccurredAt, note: String
    ) {
        self.id = id
        self.loanID = loanID
        self.amount = amount
        self.method = method
        self.paidAt = paidAt
        self.note = note
    }
}
