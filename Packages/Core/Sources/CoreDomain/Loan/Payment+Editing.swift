import Foundation

extension Payment {
    /// The Payment as it would be stored. It stays with its Loan.
    public func applying(_ changes: PaymentChanges, now: Date, in timeZone: TimeZone) throws(DomainError) -> Payment {
        let amount = changes.amount ?? amount
        guard amount != .zero else { throw DomainError.zeroAmount }
        return Payment(
            id: id,
            loanID: loanID,
            amount: amount,
            method: changes.method ?? method,
            paidAt: try LoanMoment(day: changes.day, kept: paidAt).occurredAt(now: now, in: timeZone),
            note: changes.note?.text ?? note
        )
    }
}
