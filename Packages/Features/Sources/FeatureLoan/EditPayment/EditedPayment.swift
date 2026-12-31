import CoreDomain
import Foundation

struct EditedPayment: Equatable {
    let stored: Payment
    let changes: PaymentChanges
    let loan: LoanWithPayments
    let person: Person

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

    var room: Amount {
        loan.room(for: stored.id)
    }

    var isAboveRoom: Bool {
        hasChanges && amount > room
    }
}
