/// Every live Loan with its Payments, all of it from the same moment, so a total never disagrees with its list.
public struct LoanLedger: Hashable, Sendable {
    /// Oldest first: the earliest date and hour, and on a tie the lower id.
    public let loans: [LoanWithPayments]

    public init(_ loans: [LoanWithPayments]) {
        self.loans = loans.sorted { ($0.loan.lentAt, $0.loan.id) < ($1.loan.lentAt, $1.loan.id) }
    }

    public func loan(_ id: LoanID) -> LoanWithPayments? {
        loans.first { $0.loan.id == id }
    }

    /// The Loan that this Payment is of.
    public func loan(paidWith id: PaymentID) -> LoanWithPayments? {
        loans.first { $0.payment(id) != nil }
    }

    /// Nil when no Loan is left with this Person in this direction.
    public func loans(with key: PersonKey, _ direction: LoanDirection) -> PersonLoans? {
        let loans = loans.filter { $0.loan.person.key == key && $0.loan.direction == direction }
        guard !loans.isEmpty, let person = person(key) else { return nil }
        return PersonLoans(person: person, direction: direction, loans: loans)
    }

    /// With the name of the latest Loan in either direction; on a tie the one saved first, and then the lower id.
    /// Nil when there is no Loan with them.
    public func person(_ key: PersonKey) -> Person? {
        loans.filter { $0.loan.person.key == key }
            .min { ($1.loan.lentAt, $0.savedAt, $0.loan.id) < ($0.loan.lentAt, $1.savedAt, $1.loan.id) }?
            .loan.person
    }
}
