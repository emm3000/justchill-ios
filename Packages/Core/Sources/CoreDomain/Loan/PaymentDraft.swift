/// What the pad of a Payment has collected. The Amount is for the Person, and one save can reach several Loans.
public struct PaymentDraft: Hashable, Sendable {
    public let amount: Amount
    public let method: PaymentMethod
    public let note: Note
    public let moment: LoanMoment

    public init(amount: Amount, method: PaymentMethod, note: Note, moment: LoanMoment) {
        self.amount = amount
        self.method = method
        self.note = note
        self.moment = moment
    }
}
