import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// A debt: how it is read, saved, edited and deleted. `docs/product/debts.md`, "What is stored".
struct GRDBLoanRepositoryTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let tables: LoanTables
    private let clock: MovableClock
    private let repository: GRDBLoanRepository

    init() throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        tables = LoanTables(database: database)
        clock = try MovableClock("2026-12-28T18:45:00Z")
        repository = GRDBLoanRepository(database: database, clock: clock, timeZone: try .fixture("America/Lima"))
    }

    @Test("a saved debt is one row, with its words and its local date")
    func storesALoan() async throws {
        _ = try await repository.add(draft(cents: 20_000, interest: 750, note: "Pasajes"))

        let rows = try await tables.lines(
            """
            SELECT loanId || '|' || direction || '|' || personName || '|' || personKey || '|' || principal
                || '|' || interestBps || '|' || totalDue || '|' || note || '|' || lentAt FROM loans
            """)
        #expect(rows == ["new|Lent|Ana Torres|ana torres|20000|750|21500|Pasajes|2026-12-28T13:45:00"])
        let now = clock.now.epochMilliseconds
        #expect(try await tables.times(of: "new") == [now, now, nil])
    }

    @Test("what is saved comes back as it was answered", .timeLimit(.minutes(1)))
    func readsBack() async throws {
        let saved = try await repository.add(draft(cents: 20_000, interest: 750, note: "Pasajes"))

        #expect(try await firstLedger().loans.map(\.loan) == [saved])
    }

    @Test("a Person already known is stored with the name they are shown with")
    func storesKnownName() async throws {
        try await tables.store(AnaLoans.both())

        let saved = try await repository.add(draft(person: "ana torres"))

        #expect(saved.person.name == "Ana Torres")
    }

    @Test("a row that cannot be read does not stop a debt with somebody else")
    func savesBesideABrokenRow() async throws {
        try await tables.store(AnaLoans.both())
        try await tables.execute("UPDATE loans SET lentAt = 'ayer'")

        let saved = try await repository.add(draft(person: "Luis"))

        #expect(try await tables.liveIDs().contains(saved.id.rawValue))
    }

    @Test("saving an id that is already stored writes nothing")
    func savesOnce() async throws {
        let first = try await repository.add(draft(cents: 100))
        let before = try await tables.everything()

        let second = try await repository.add(draft(cents: 200))

        #expect(second == first)
        #expect(try await tables.everything() == before)
    }

    @Test("deleted Loans and Payments are not read", .timeLimit(.minutes(1)))
    func leavesDeletedOut() async throws {
        try await tables.store(AnaLoans.both())
        try await tables.execute(
            """
            UPDATE loans SET deletedAt = 1 WHERE loanId = 'lunch';
            UPDATE loan_payments SET deletedAt = 1;
            """)

        let loans = try await firstLedger().loans

        #expect(loans.map(\.loan.id) == [LoanID("concert")])
        #expect(loans.map(\.payments) == [[]])
    }

    @Test("a key that a copy brought is read as it was stored", .timeLimit(.minutes(1)))
    func keepsStoredKey() async throws {
        try await tables.store(AnaLoans.both())
        try await tables.execute("UPDATE loans SET personKey = 'anita'")

        #expect(try await firstLedger().loans.map(\.loan.person.key.rawValue) == ["anita", "anita"])
    }

    @Test("an Interest out of range, which a copy can bring, is read", .timeLimit(.minutes(1)))
    func readsOddInterest() async throws {
        try await tables.store(AnaLoans.both())
        try await tables.execute("UPDATE loans SET interestBps = 20000")

        #expect(try await firstLedger().loans.map(\.loan.interest.basisPoints) == [20_000, 20_000])
    }

    @Test("a write arrives with no new subscription", .timeLimit(.minutes(1)))
    func observesWrites() async throws {
        try await tables.store(AnaLoans.both())
        var iterator = repository.ledger.makeAsyncIterator()
        _ = try await iterator.next(isolation: #isolation)

        _ = try await repository.delete(PaymentID("concert-paid-1"))
        let ledger = try #require(try await iterator.next(isolation: #isolation))

        #expect(ledger.total(.lent)?.cents == 30_000)
    }

    @Test("an edit writes what changed, and keeps when it was saved", .timeLimit(.minutes(1)))
    func editsALoan() async throws {
        try await tables.store(AnaLoans.both())
        let changes = LoanChanges(
            person: try Person(typed: "Luis"),
            principal: try Amount(cents: 20_000),
            interest: Interest(basisPoints: 1_000),
            note: Note("Concierto"),
            day: try .fixture("2026-11-23"))

        try await repository.edit(AnaLoans.concert().loan, with: changes)

        let edited = try #require(try await firstLedger().loan(LoanID("concert")))
        let expected = try LoanWithPayments.fixture(
            "concert", person: "Luis", cents: 20_000, interest: Interest(stored: 1_000), totalDue: 22_000,
            note: "Concierto", on: "2026-11-23", paid: [(5_500, "2026-12-20")])
        #expect(edited.loan == expected.loan)
        #expect(edited.payments == expected.payments)
        #expect(try await tables.times(of: "concert") == [1, clock.now.epochMilliseconds, nil])
        #expect(try await tables.times(of: "lunch") == [1, 1, nil])
    }

    @Test("a debt moved to another Person takes its Payments", .timeLimit(.minutes(1)))
    func movesPayments() async throws {
        try await tables.store(AnaLoans.both())

        try await repository.edit(AnaLoans.concert().loan, with: LoanChanges(person: Person(typed: "Luis")))

        let ledger = try await firstLedger()
        let ana = try #require(ledger.loans(with: PersonKey("Ana Torres"), .lent))
        #expect(ledger.loans(with: PersonKey("Luis"), .lent)?.balance.cents == 12_500)
        #expect(ana.balance.cents == 12_000)
        #expect(ana.openSince == (try .fixture("2026-12-12")))
    }

    @Test("a debt moved to another Person who is known takes the name they are shown with", .timeLimit(.minutes(1)))
    func movesToKnownName() async throws {
        try await tables.store(
            AnaLoans.both() + [.fixture("luis", person: "Luis Ávila", cents: 100, on: "2026-12-01")])

        try await repository.edit(AnaLoans.concert().loan, with: LoanChanges(person: Person(typed: "luis avila")))

        #expect(try await firstLedger().loan(LoanID("concert"))?.loan.person.name == "Luis Ávila")
    }

    @Test("an edit of a debt that changed elsewhere writes nothing")
    func refusesAChangedLoan() async throws {
        try await tables.store(AnaLoans.both())
        try await tables.execute("UPDATE loans SET principal = 17000, totalDue = 17000 WHERE loanId = 'concert'")
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) {
            try await repository.edit(AnaLoans.concert().loan, with: LoanChanges(note: Note("Concierto")))
        }
        #expect(try await tables.everything() == before)
    }

    @Test("an edit is checked against a Payment that the page had not seen")
    func checksStoredPayments() async throws {
        try await tables.store(AnaLoans.both())
        let before = try await tables.everything()

        await #expect(throws: DomainError.totalDueBelowPaid) {
            try await repository.edit(AnaLoans.concert().loan, with: LoanChanges(principal: Amount(cents: 5_499)))
        }
        #expect(try await tables.everything() == before)
    }

    @Test("deleting a debt marks it and its live Payments with the same time")
    func deletesWithPayments() async throws {
        try await tables.store(AnaLoans.both())

        let deleted = try await repository.delete(LoanID("concert"))

        let now = clock.now.epochMilliseconds
        #expect(try await tables.times(of: "concert") == [1, now, now])
        #expect(try await tables.times(of: "concert-paid-1") == [1, now, now])
        #expect(try await tables.liveIDs() == ["lunch"])
        #expect(deleted.loan.loan == (try AnaLoans.concert().loan))
        #expect(deleted.loan.payments.count == 1)
    }

    @Test("a debt that cannot be marked keeps its Payments")
    func deletesAllOrNothing() async throws {
        try await tables.store(AnaLoans.both())
        try await tables.refuse("UPDATE", on: "loans", when: "NEW.deletedAt IS NOT NULL")
        let before = try await tables.everything()

        await #expect(throws: DomainError.storageFailure) { try await repository.delete(LoanID("concert")) }
        #expect(try await tables.everything() == before)
    }

    @Test("a debt that is no longer there cannot be deleted")
    func refusesToDeleteTwice() async throws {
        try await tables.store(AnaLoans.both())
        _ = try await repository.delete(LoanID("concert"))

        await #expect(throws: DomainError.changedSinceShown) { try await repository.delete(LoanID("concert")) }
    }

    private func draft(
        person: String = "Ana Torres", cents: Int64 = 5_000, interest: Int = 0, note: String = ""
    ) throws -> LoanDraft {
        LoanDraft(
            id: LoanID("new"),
            direction: .lent,
            person: try Person(typed: person),
            principal: try Amount(cents: cents),
            interest: Interest(stored: interest),
            note: try #require(Note(note)),
            moment: LoanMoment()
        )
    }

    private func firstLedger() async throws -> LoanLedger {
        var iterator = repository.ledger.makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation))
    }
}
