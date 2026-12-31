import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// A Payment: how it is saved over several debts, edited and deleted.
struct GRDBPaymentTests {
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

    @Test("a Payment is one row for each debt it reaches", .timeLimit(.minutes(1)))
    func storesOneRowPerLoan() async throws {
        let payments = try await repository.add(payment(20_000), to: shownToAna())

        let rows = try await tables.lines(
            """
            SELECT loanId || '|' || amount || '|' || method || '|' || paidAt || '|' || note
            FROM loan_payments WHERE createdAt > 1 ORDER BY amount DESC
            """)
        #expect(
            rows == [
                "concert|12500|Transfer|2026-12-28T13:45:00|Yape", "lunch|7500|Transfer|2026-12-28T13:45:00|Yape",
            ])
        #expect(try await shownToAna().loans.flatMap(\.payments).filter { $0.note == "Yape" } == payments)
        #expect(try await shownToAna().balance.cents == 4_500)
    }

    @Test("a Payment that reaches three debts and fails on the third writes nothing", .timeLimit(.minutes(1)))
    func writesAllOrNothing() async throws {
        try await tables.store([.fixture("third", cents: 10_000, on: "2026-12-20")])
        try await tables.refuse("INSERT", on: "loan_payments", when: "NEW.loanId = 'third'")
        let shown = try await shownToAna()
        let before = try await tables.everything()

        await #expect(throws: DomainError.storageFailure) {
            try await repository.add(payment(30_000), to: shown)
        }
        #expect(try await tables.everything() == before)
    }

    @Test(
        "a Payment whose debts changed since the pad read them writes nothing", .timeLimit(.minutes(1)),
        arguments: [
            "UPDATE loans SET principal = 17000, totalDue = 17000 WHERE loanId = 'concert'",
            "UPDATE loan_payments SET amount = 5400",
            "UPDATE loan_payments SET deletedAt = 1",
            "UPDATE loans SET deletedAt = 1 WHERE loanId = 'lunch'",
        ])
    func refusesChangedLoans(change: String) async throws {
        let shown = try await shownToAna()
        try await tables.execute(change)
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) {
            try await repository.add(payment(20_000), to: shown)
        }
        #expect(try await tables.everything() == before)
    }

    @Test("a second tap does not write the Payment again", .timeLimit(.minutes(1)))
    func savesOnce() async throws {
        let shown = try await shownToAna()
        _ = try await repository.add(payment(100), to: shown)

        await #expect(throws: DomainError.changedSinceShown) {
            try await repository.add(payment(100), to: shown)
        }
        #expect(try await shownToAna().balance.cents == 24_400)
    }

    @Test("an edit writes what changed, and keeps when it was saved", .timeLimit(.minutes(1)))
    func editsAPayment() async throws {
        let shown = try AnaLoans.concert().payments[0]
        let changes = PaymentChanges(
            amount: try Amount(cents: 18_000), method: .transfer, note: Note("Yape"), day: try .fixture("2026-12-21"))

        try await repository.edit(shown, with: changes)

        let edited = Payment(
            id: shown.id, loanID: shown.loanID, amount: try Amount(cents: 18_000), method: .transfer,
            paidAt: try .fixture("2026-12-21"), note: "Yape")
        #expect(try await shownToAna().loans.flatMap(\.payments) == [edited])
        #expect(try await tables.times(of: "concert-paid-1") == [1, clock.now.epochMilliseconds, nil])
    }

    @Test("an edit that no longer fits beside another Payment writes nothing")
    func refusesWhatDoesNotFit() async throws {
        try await tables.execute(
            """
            INSERT INTO loan_payments (paymentId, loanId, amount, method, paidAt, createdAt, updatedAt)
            VALUES ('unseen', 'concert', 10000, 'Cash', '2026-12-21T12:00:00', 1, 1)
            """)
        let before = try await tables.everything()

        await #expect(throws: DomainError.paymentAboveRemaining) {
            try await repository.edit(
                AnaLoans.concert().payments[0], with: PaymentChanges(amount: Amount(cents: 8_001)))
        }
        #expect(try await tables.everything() == before)
    }

    @Test("an edit of a Payment that changed elsewhere writes nothing")
    func refusesAChangedPayment() async throws {
        try await tables.execute("UPDATE loan_payments SET note = 'Plin'")
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) {
            try await repository.edit(AnaLoans.concert().payments[0], with: PaymentChanges(method: .transfer))
        }
        #expect(try await tables.everything() == before)
    }

    @Test("deleting one part of a Payment leaves the other", .timeLimit(.minutes(1)))
    func deletesOnePart() async throws {
        let payments = try await repository.add(payment(20_000), to: shownToAna())

        let deleted = try await repository.delete(payments[1].id)

        #expect(deleted.payment == payments[1])
        #expect(deleted.loan == (try AnaLoans.lunch().loan))
        #expect(try await shownToAna().balance.cents == 12_000)
        let now = clock.now.epochMilliseconds
        #expect(try await tables.times(of: payments[1].id.rawValue) == [now, now, now])
    }

    private func payment(_ cents: Int64) throws -> PaymentDraft {
        PaymentDraft(
            amount: try Amount(cents: cents), method: .transfer, note: try #require(Note("Yape")),
            moment: LoanMoment())
    }

    /// What the pad of a Payment by Ana has read.
    private func shownToAna() async throws -> PersonLoans {
        var iterator = repository.ledger.makeAsyncIterator()
        let ledger = try #require(try await iterator.next(isolation: #isolation))
        return try #require(ledger.loans(with: PersonKey("Ana Torres"), .lent))
    }
}
