public struct PaymentRequest: Hashable, Sendable {
    private static let mostLoansNamed = 3

    public let person: Person
    public let amount: Amount
    public let namedLoans: [Loan]
    public let paid: Amount?

    public init?(for loans: PersonLoans) {
        guard loans.direction == .lent, let left = loans.balance.open else { return nil }
        let counted = loans.loans.filter { $0.remaining != .zero }
        let paid = counted.flatMap(\.payments).total
        person = loans.person
        amount = left
        namedLoans = counted.count > Self.mostLoansNamed ? [] : counted.map(\.loan)
        self.paid = paid == .zero ? nil : paid
    }
}
