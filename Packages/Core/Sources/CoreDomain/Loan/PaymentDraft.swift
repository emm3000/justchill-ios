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
