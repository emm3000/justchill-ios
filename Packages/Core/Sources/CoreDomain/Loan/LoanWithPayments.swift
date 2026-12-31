import Foundation

/// A Loan with what was paid of it, both read at the same moment.
public struct LoanWithPayments: Hashable, Sendable {
    public let loan: Loan
    public let savedAt: Date
    /// Oldest first.
    public let payments: [Payment]

    public init(loan: Loan, savedAt: Date, payments: [Payment]) {
        self.loan = loan
        self.savedAt = savedAt
        self.payments = payments.sorted { ($0.paidAt, $0.id) < ($1.paidAt, $1.id) }
    }

    public var paid: Amount {
        payments.total
    }

    public var remaining: LoanBalance {
        LoanBalance(due: loan.totalDue, paid: paid)
    }

    /// The Total due would be less than what was paid. False when it cannot be worked out, which has its own refusal.
    public func isBelowPaid(applying changes: LoanChanges) -> Bool {
        guard let totalDue = try? loan.totalDue(applying: changes) else { return false }
        return totalDue < paid
    }

    public func payment(_ id: PaymentID) -> Payment? {
        payments.first { $0.id == id }
    }

    /// The most this Payment can be: the Total due minus the other Payments.
    public func room(for paymentID: PaymentID) -> Amount {
        let others = payments.filter { $0.id != paymentID }.total
        return LoanBalance(due: loan.totalDue, paid: others).open ?? .zero
    }

    func applying(_ changes: LoanChanges, now: Date, in timeZone: TimeZone) throws(DomainError) -> Loan {
        let changed = try loan.applying(changes, now: now, in: timeZone)
        guard !isBelowPaid(applying: changes) else { throw DomainError.totalDueBelowPaid }
        return changed
    }

    func applying(
        _ changes: PaymentChanges, to payment: Payment, now: Date, in timeZone: TimeZone
    ) throws(DomainError) -> Payment {
        let changed = try payment.applying(changes, now: now, in: timeZone)
        guard changed.amount <= room(for: payment.id) else { throw DomainError.paymentAboveRemaining }
        return changed
    }
}
