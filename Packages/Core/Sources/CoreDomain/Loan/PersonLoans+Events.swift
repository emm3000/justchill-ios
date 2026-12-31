/// A row of "Lo que pasó".
public enum LoanEvent: Hashable, Sendable {
    case loan(Loan)
    case payment(Payment, of: Loan)
}

extension PersonLoans {
    /// The latest first. At the same date and hour a Payment goes above a Loan, and then the lower id first.
    public var events: [LoanEvent] {
        let payments = loans.flatMap { loan in loan.payments.map { (payment: $0, loan: loan.loan) } }
            .sorted { ($1.payment.paidAt, $0.payment.id) < ($0.payment.paidAt, $1.payment.id) }
        let lent = loans.map(\.loan).sorted { ($1.lentAt, $0.id) < ($0.lentAt, $1.id) }

        var events: [LoanEvent] = []
        var unlistedLoans = lent[...]
        for (payment, loan) in payments {
            while let next = unlistedLoans.first, next.lentAt > payment.paidAt {
                events.append(.loan(next))
                unlistedLoans.removeFirst()
            }
            events.append(.payment(payment, of: loan))
        }
        return events + unlistedLoans.map { .loan($0) }
    }
}
