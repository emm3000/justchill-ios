import Foundation

/// What each write would store, checked against what is stored now. A repository calls these inside its transaction.
extension LoanLedger {
    /// A Person already known keeps the name they are shown with.
    public func loan(recording draft: LoanDraft, now: Date, in timeZone: TimeZone) throws(DomainError) -> Loan {
        try Loan(recording: draft.with(person(draft.person.key) ?? draft.person), now: now, in: timeZone)
    }

    /// Refuses when a Loan of that Person and direction, or what was paid of it, is not what the pad showed.
    public func payments(
        recording draft: PaymentDraft, to shown: PersonLoans, now: Date, in timeZone: TimeZone
    ) throws(DomainError) -> [Payment] {
        guard let stored = loans(with: shown.person.key, shown.direction), stored.loans == shown.loans else {
            throw DomainError.changedSinceShown
        }
        return try stored.payments(recording: draft, now: now, in: timeZone)
    }

    /// Moved to another Person who is known, the Loan takes the name they are shown with.
    /// With its own Person, the name is stored as it was written.
    public func loan(
        applying changes: LoanChanges, to shown: Loan, now: Date, in timeZone: TimeZone
    ) throws(DomainError) -> Loan {
        guard let stored = loan(shown.id), stored.loan == shown else { throw DomainError.changedSinceShown }
        guard let person = changes.person, person.key != shown.person.key else {
            return try stored.applying(changes, now: now, in: timeZone)
        }
        return try stored.applying(changes.with(self.person(person.key) ?? person), now: now, in: timeZone)
    }

    public func payment(
        applying changes: PaymentChanges, to shown: Payment, now: Date, in timeZone: TimeZone
    ) throws(DomainError) -> Payment {
        guard let stored = loan(shown.loanID), stored.payments.contains(shown) else {
            throw DomainError.changedSinceShown
        }
        return try stored.applying(changes, to: shown, now: now, in: timeZone)
    }

    /// A Loan just saved can be undone while it is as it was left, with no Payment.
    public func checkCanUndoAdding(_ loan: Loan) throws(DomainError) {
        guard let stored = self.loan(loan.id), stored.loan == loan, stored.payments.isEmpty else {
            throw DomainError.changedSinceShown
        }
    }

    /// The Payments of one save can be undone while every one of them is as it was left.
    public func checkCanUndoAdding(_ payments: [Payment]) throws(DomainError) {
        let stored = Set(loans.flatMap(\.payments))
        guard stored.isSuperset(of: payments) else { throw DomainError.changedSinceShown }
    }
}

extension LoanDraft {
    fileprivate func with(_ person: Person) -> LoanDraft {
        LoanDraft(
            id: id, direction: direction, person: person, principal: principal, interest: interest, note: note,
            moment: moment)
    }
}

extension LoanChanges {
    fileprivate func with(_ person: Person) -> LoanChanges {
        LoanChanges(person: person, principal: principal, interest: interest, note: note, day: day)
    }
}
