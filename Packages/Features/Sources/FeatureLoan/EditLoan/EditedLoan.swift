import CoreDomain
import Foundation

struct EditedLoan: Equatable {
    let stored: LoanWithPayments
    let changes: LoanChanges

    var direction: LoanDirection {
        stored.loan.direction
    }

    var person: Person {
        changes.person ?? stored.loan.person
    }

    var principal: Amount {
        changes.principal ?? stored.loan.principal
    }

    var interest: Interest {
        changes.interest ?? stored.loan.interest
    }

    var note: String {
        changes.note?.text ?? stored.loan.note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var noteOrNone: String {
        note.isEmpty ? "Sin nota" : note
    }

    var day: Day {
        changes.day ?? Day(stored.loan.lentAt)
    }

    var hasChanges: Bool {
        !changes.isEmpty
    }

    var isBelowPaid: Bool {
        hasChanges && stored.isBelowPaid(applying: changes)
    }
}
