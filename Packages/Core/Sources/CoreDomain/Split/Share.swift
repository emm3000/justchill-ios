public struct Share: Hashable, Sendable {
    public let person: Person
    public let amount: Amount

    public init(person: Person, amount: Amount) {
        self.person = person
        self.amount = amount
    }
}
