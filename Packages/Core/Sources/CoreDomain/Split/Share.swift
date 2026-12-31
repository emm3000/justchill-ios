/// The part of a split Spend that one Person bears.
public struct Share: Hashable, Sendable {
    public let person: Person
    public let amount: Amount

    public init(person: Person, amount: Amount) {
        self.person = person
        self.amount = amount
    }
}
