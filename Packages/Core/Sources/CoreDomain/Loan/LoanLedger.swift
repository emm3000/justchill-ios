public struct LoanLedger: Hashable, Sendable {
    public let loans: [LoanWithPayments]

    public init(_ loans: [LoanWithPayments]) {
        self.loans = loans.sorted { ($0.loan.lentAt, $0.loan.id) < ($1.loan.lentAt, $1.loan.id) }
    }

    public func loan(_ id: LoanID) -> LoanWithPayments? {
        loans.first { $0.loan.id == id }
    }

    public func loan(paidWith id: PaymentID) -> LoanWithPayments? {
        loans.first { $0.payment(id) != nil }
    }

    public func loans(with key: PersonKey, _ direction: LoanDirection) -> PersonLoans? {
        let loans = loans.filter { $0.loan.person.key == key && $0.loan.direction == direction }
        guard !loans.isEmpty, let person = person(key) else { return nil }
        return PersonLoans(person: person, direction: direction, loans: loans)
    }

    public func person(_ key: PersonKey) -> Person? {
        loans.filter { $0.loan.person.key == key }
            .min { ($1.loan.lentAt, $0.savedAt, $0.loan.id) < ($0.loan.lentAt, $1.savedAt, $1.loan.id) }?
            .loan.person
    }
}
