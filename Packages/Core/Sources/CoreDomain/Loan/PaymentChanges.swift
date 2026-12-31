/// What a person changed on the page of a Payment. Nil is a value left as it is stored.
public struct PaymentChanges: Hashable, Sendable {
    public let amount: Amount?
    public let method: PaymentMethod?
    public let note: Note?
    public let day: Day?

    public init(amount: Amount? = nil, method: PaymentMethod? = nil, note: Note? = nil, day: Day? = nil) {
        self.amount = amount
        self.method = method
        self.note = note
        self.day = day
    }
}
