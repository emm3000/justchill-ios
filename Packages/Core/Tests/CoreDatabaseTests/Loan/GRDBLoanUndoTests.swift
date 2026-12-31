import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// "Deshacer" after each save and each delete.
struct GRDBLoanUndoTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let tables: LoanTables
    private let clock: MovableClock
    private let repository: GRDBLoanRepository

    init() async throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        tables = LoanTables(database: database)
        clock = try MovableClock("2026-12-28T18:45:00Z")
        repository = GRDBLoanRepository(database: database, clock: clock, timeZone: try .fixture("America/Lima"))
        try await tables.store(AnaLoans.both())
    }

    @Test("undoing a debt saved deletes it, and the pad saves again under a new id")
    func undoesALoan() async throws {
        let saved = try await repository.add(draft("first", person: "Ana Torres"))

        try await repository.undoAdding(saved)
        try clock.move(to: "2026-12-28T18:47:00Z")
        let second = try await repository.add(
            draft("second", person: "Luis", moment: LoanMoment(kept: saved.lentAt)))

        #expect(try await tables.liveIDs() == ["concert", "lunch", "second", "concert-paid-1"])
        #expect(second.lentAt == (try .fixture("2026-12-28 13:45:00")))
    }

    @Test("the id of a deleted debt cannot be saved again")
    func refusesADeletedID() async throws {
        let first = try draft("first", person: "Ana Torres")
        try await repository.undoAdding(repository.add(first))
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.add(first) }
        #expect(try await tables.everything() == before)
    }

    @Test("a debt saved and since edited is not undone")
    func keepsAnEditedLoan() async throws {
        let saved = try await repository.add(draft("first", person: "Ana Torres"))
        try await repository.edit(saved, with: LoanChanges(note: Note("Pan")))
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoAdding(saved) }
        #expect(try await tables.everything() == before)
    }

    @Test("a debt saved and since paid in part is not undone")
    func keepsAPaidLoan() async throws {
        let paid = try AnaLoans.concert().loan
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoAdding(paid) }
        #expect(try await tables.everything() == before)
    }

    @Test("undoing a Payment deletes every row that save wrote", .timeLimit(.minutes(1)))
    func undoesAPayment() async throws {
        let payments = try await savePayment(20_000)

        try await repository.undoAdding(payments)

        #expect(try await tables.liveIDs() == ["concert", "lunch", "concert-paid-1"])
        #expect(try await ledger().total(.lent)?.cents == 24_500)
    }

    @Test("a Payment with one part since deleted is not undone", .timeLimit(.minutes(1)))
    func keepsAPaymentPartlyDeleted() async throws {
        let payments = try await savePayment(20_000)
        _ = try await repository.delete(payments[1].id)
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoAdding(payments) }
        #expect(try await tables.everything() == before)
    }

    @Test("a Payment with one part since edited is not undone", .timeLimit(.minutes(1)))
    func keepsAnEditedPayment() async throws {
        let payments = try await savePayment(20_000)
        try await repository.edit(payments[0], with: PaymentChanges(method: .transfer))
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoAdding(payments) }
        #expect(try await tables.everything() == before)
    }

    @Test("undoing a delete brings back the debt and only the Payments deleted with it")
    func undoesALoanDeleted() async throws {
        try await tables.execute(
            """
            INSERT INTO loan_payments (paymentId, loanId, amount, method, paidAt, createdAt, updatedAt)
            VALUES ('before', 'concert', 100, 'Cash', '2026-12-21T12:00:00', 1, 1)
            """)
        _ = try await repository.delete(PaymentID("before"))
        // At the same instant, so the time of the mark cannot tell one delete from the other.
        let deleted = try await repository.delete(LoanID("concert"))
        #expect(deleted.loan.payments.map(\.id) == [PaymentID("concert-paid-1")])

        try await repository.undoDeleting(deleted)

        #expect(try await tables.liveIDs() == ["concert", "lunch", "concert-paid-1"])
        #expect(try await tables.times(of: "concert") == [1, clock.now.epochMilliseconds, nil])
    }

    @Test("an undo that fails half way brings nothing back")
    func undoesAllOrNothing() async throws {
        let deleted = try await repository.delete(LoanID("concert"))
        try await tables.refuse("UPDATE", on: "loan_payments", when: "NEW.deletedAt IS NULL")
        let before = try await tables.everything()

        await #expect(throws: DomainError.storageFailure) { try await repository.undoDeleting(deleted) }
        #expect(try await tables.everything() == before)
    }

    @Test("an undo that failed can be tried again")
    func undoesOnASecondTry() async throws {
        let deleted = try await repository.delete(LoanID("concert"))
        try await tables.refuse("UPDATE", on: "loan_payments", when: "NEW.deletedAt IS NULL")
        await #expect(throws: DomainError.storageFailure) { try await repository.undoDeleting(deleted) }
        try await tables.execute("DROP TRIGGER refuse")

        try await repository.undoDeleting(deleted)

        #expect(try await tables.liveIDs() == ["concert", "lunch", "concert-paid-1"])
    }

    @Test("a write made with the clock moved back also ends an undo")
    func refusesAfterTheClockMovesBack() async throws {
        let deleted = try await repository.delete(LoanID("concert"))
        try clock.move(to: "2026-12-01T12:00:00Z")
        _ = try await repository.add(draft("new", person: "Luis"))

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoDeleting(deleted) }
    }

    @Test("undoing the delete of a Payment brings it back")
    func undoesAPaymentDeleted() async throws {
        let deleted = try await repository.delete(PaymentID("concert-paid-1"))

        try await repository.undoDeleting(deleted)

        #expect(try await tables.liveIDs() == ["concert", "lunch", "concert-paid-1"])
    }

    @Test("a delete is undone only once")
    func undoesOnce() async throws {
        let deleted = try await repository.delete(PaymentID("concert-paid-1"))
        try await repository.undoDeleting(deleted)

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoDeleting(deleted) }
    }

    @Test("a Movement saved after a delete ends its undo")
    func refusesAfterAMovement() async throws {
        let deletedPayment = try await repository.delete(PaymentID("concert-paid-1"))
        let deletedLoan = try await repository.delete(LoanID("concert"))
        try await GRDBMovementRepository(database: database, clock: clock).add(
            Movement(
                id: MovementID("lunch"), type: .spend, amount: try Amount(cents: 100), description: "",
                occurredAt: try .fixture("2026-12-28"), accountID: .seededCash, categoryID: nil))

        await #expect(throws: DomainError.changedSinceShown) {
            try await repository.undoDeleting(deletedPayment)
        }
        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoDeleting(deletedLoan) }
        #expect(try await tables.liveIDs() == ["lunch"])
    }

    private func savePayment(_ cents: Int64) async throws -> [Payment] {
        let shown = try #require(try await ledger().loans(with: PersonKey("Ana Torres"), .lent))
        let draft = PaymentDraft(amount: try Amount(cents: cents), method: .cash, note: .none, moment: LoanMoment())
        return try await repository.add(draft, to: shown)
    }

    private func draft(_ id: String, person: String, moment: LoanMoment = LoanMoment()) throws -> LoanDraft {
        LoanDraft(
            id: LoanID(id), direction: .lent, person: try Person(typed: person), principal: try Amount(cents: 5_000),
            interest: .none, note: .none, moment: moment)
    }

    private func ledger() async throws -> LoanLedger {
        var iterator = repository.ledger.makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation))
    }
}
