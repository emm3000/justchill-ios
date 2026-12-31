import CoreDomain
import Foundation

/// A stored Payment with what the person changed over it: what its page shows.
struct EditedPayment: Equatable {
    let stored: Payment
    /// Only what differs from `stored`.
    let changes: PaymentChanges
    /// The debt it is of, with every Payment of it.
    let loan: LoanWithPayments
    /// With the name as it is shown now.
    let person: Person

    /// Nil when it is no longer there.
    init?(_ id: PaymentID, in ledger: LoanLedger, changes: PaymentChanges) {
        guard let loan = ledger.loan(paidWith: id), let stored = loan.payment(id) else { return nil }
        self.stored = stored
        self.changes = changes
        self.loan = loan
        person = ledger.person(loan.loan.person.key) ?? loan.loan.person
    }

    var direction: LoanDirection {
        loan.loan.direction
    }

    var amount: Amount {
        changes.amount ?? stored.amount
    }

    var method: PaymentMethod {
        changes.method ?? stored.method
    }

    var note: String {
        changes.note?.text ?? stored.note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var noteOrNone: String {
        note.isEmpty ? "Sin nota" : note
    }

    var day: Day {
        changes.day ?? Day(stored.paidAt)
    }

    var hasChanges: Bool {
        !changes.isEmpty
    }

    /// The most it can be.
    var room: Amount {
        loan.room(for: stored.id)
    }

    /// Saving it would be refused, because its debt cannot take so much.
    var isAboveRoom: Bool {
        hasChanges && amount > room
    }
}
