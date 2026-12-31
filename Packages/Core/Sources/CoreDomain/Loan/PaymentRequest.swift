/// What the message that asks a Person for the money says. `docs/product/debts.md`, "Pedirle la plata".
public struct PaymentRequest: Hashable, Sendable {
    private static let mostLoansNamed = 3

    public let person: Person
    /// The Person balance.
    public let amount: Amount
    /// Where the Amount comes from, oldest first. Empty when there are too many Loans to name.
    public let namedLoans: [Loan]
    /// What was already paid of every Loan it counts, named or not. Nil when nothing was.
    public let paid: Amount?

    /// Nil with nothing left to pay, and for money that the user borrowed.
    public init?(for loans: PersonLoans) {
        guard loans.direction == .lent, let left = loans.balance.open else { return nil }
        // One with more paid than due counts too, or the message would not add up to the balance.
        let counted = loans.loans.filter { $0.remaining != .zero }
        let paid = counted.flatMap(\.payments).total
        person = loans.person
        amount = left
        namedLoans = counted.count > Self.mostLoansNamed ? [] : counted.map(\.loan)
        self.paid = paid == .zero ? nil : paid
    }
}
