import Foundation

/// What the pad of a Payment says about the Amount typed.
public enum PaymentAnswer: Hashable, Sendable {
    case nothingLeft
    case noAmount
    case aboveBalance(Amount)
    case settles
    case leaves(Amount)
}

/// The part of a Payment that goes to one Loan.
public struct PaymentPart: Hashable, Sendable {
    public let loan: Loan
    public let amount: Amount
}

extension PersonLoans {
    public func answer(to amount: Amount) -> PaymentAnswer {
        guard let left = balance.open else { return .nothingLeft }
        guard amount != .zero else { return .noAmount }
        guard amount <= left else { return .aboveBalance(left) }
        guard let leftAfter = LoanBalance(due: left, paid: amount).open else { return .settles }
        return .leaves(leftAfter)
    }

    /// Where the Amount goes: the oldest Loan with something left, up to what it has left, then the next.
    /// Nothing when the Amount cannot be saved.
    public func parts(of amount: Amount) -> [PaymentPart] {
        switch answer(to: amount) {
        case .nothingLeft, .noAmount, .aboveBalance: return []
        case .settles, .leaves: break
        }
        var unplaced = amount
        var parts: [PaymentPart] = []
        for loan in loans {
            guard let left = loan.remaining.open, unplaced != .zero else { continue }
            let part = min(left, unplaced)
            parts.append(PaymentPart(loan: loan.loan, amount: part))
            unplaced = Amount(validCents: unplaced.cents - part.cents)
        }
        return parts
    }

    /// "La mitad": half of what is left, rounded up to the cent. Nil when nothing is left.
    public var half: Amount? {
        balance.open.map { Amount(validCents: ($0.cents + 1) / 2) }
    }

    /// One Payment for each Loan it reaches, all with the same method, date and note.
    func payments(recording draft: PaymentDraft, now: Date, in timeZone: TimeZone) throws(DomainError) -> [Payment] {
        guard draft.amount != .zero else { throw DomainError.zeroAmount }
        let parts = parts(of: draft.amount)
        guard !parts.isEmpty else { throw DomainError.paymentAboveRemaining }
        let paidAt = try draft.moment.occurredAt(now: now, in: timeZone)
        return parts.map { part in
            Payment(
                id: .unique(),
                loanID: part.loan.id,
                amount: part.amount,
                method: draft.method,
                paidAt: paidAt,
                note: draft.note.text
            )
        }
    }
}
