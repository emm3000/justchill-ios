import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// `docs/product/copies.md`, "If the ledger changed meanwhile".
struct GRDBRestoreRefusalTests {
    private let directory: TemporaryDirectory
    private let tables: LedgerTables
    private let repository: GRDBSnapshotRepository
    private let copy: Ledger

    init() async throws {
        directory = try TemporaryDirectory()
        let database = try AppDatabase.open(at: directory.databaseURL)
        tables = LedgerTables(database: database)
        repository = GRDBSnapshotRepository(database: database, clock: try FixedClock("2026-12-28T18:45:00Z"))
        copy = try EditableLedger.example().ledger
        try await tables.storePhoneInUse()
    }

    @Test(
        "one field of one live row changed since it was shown writes nothing",
        arguments: [
            "UPDATE accounts SET name = 'Otra' WHERE accountId = 'acc-interbank'",
            "UPDATE accounts SET type = 'Cash' WHERE accountId = 'acc-interbank'",
            "UPDATE categories SET name = 'Otra' WHERE categoryId = 'cat-gato'",
            "UPDATE categories SET icon = 'food' WHERE categoryId = 'cat-gato'",
            "UPDATE categories SET color = 'red' WHERE categoryId = 'cat-gato'",
            "UPDATE transactions SET amount = 991 WHERE transactionId = 'mov-1'",
            "UPDATE transactions SET description = 'Otra' WHERE transactionId = 'mov-1'",
            "UPDATE transactions SET occurredAt = '2026-10-01T08:00:01' WHERE transactionId = 'mov-1'",
            "UPDATE transactions SET categoryId = NULL WHERE transactionId = 'mov-1'",
            "UPDATE transactions SET categoryId = NULL, type = 'Income' WHERE transactionId = 'mov-6'",
            "UPDATE transactions SET accountId = 'ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3' WHERE transactionId = 'mov-1'",
            "UPDATE loans SET direction = 'Lent' WHERE loanId = 'loan-rosa'",
            "UPDATE loans SET personName = 'Otra' WHERE loanId = 'loan-rosa'",
            "UPDATE loans SET personKey = 'otra' WHERE loanId = 'loan-rosa'",
            "UPDATE loans SET principal = 3 WHERE loanId = 'loan-rosa'",
            "UPDATE loans SET interestBps = 6 WHERE loanId = 'loan-rosa'",
            "UPDATE loans SET totalDue = 3 WHERE loanId = 'loan-rosa'",
            "UPDATE loans SET note = 'Otra' WHERE loanId = 'loan-rosa'",
            "UPDATE loans SET lentAt = '2026-01-01T08:00:01' WHERE loanId = 'loan-rosa'",
            "UPDATE loan_payments SET loanId = 'loan-rosa' WHERE paymentId = 'pay-1'",
            "UPDATE loan_payments SET amount = 2 WHERE paymentId = 'pay-1'",
            "UPDATE loan_payments SET method = 'Cash' WHERE paymentId = 'pay-1'",
            "UPDATE loan_payments SET paidAt = '2026-12-21T08:00:01' WHERE paymentId = 'pay-1'",
            "UPDATE loan_payments SET note = 'Otra' WHERE paymentId = 'pay-1'",
            "UPDATE monthly_limits SET amount = 100001 WHERE month = '2026-11'",
            "UPDATE monthly_limits SET amount = NULL WHERE month = '2026-11'",
            "UPDATE transactions SET deletedAt = 9 WHERE transactionId = 'mov-6'",
            "UPDATE transactions SET deletedAt = NULL WHERE transactionId = 'mov-3'",
        ])
    func refusesAChangedLedger(change: String) async throws {
        let shown = try await repository.ledger()
        try await tables.execute(change)
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) {
            try await repository.restore(copy, replacing: shown)
        }

        #expect(try await tables.everything() == before)
    }

    @Test("shown again with its change, it lands")
    func landsOnASecondTry() async throws {
        let shown = try await repository.ledger()
        try await tables.execute("UPDATE transactions SET amount = 9 WHERE transactionId = 'mov-1'")
        await #expect(throws: DomainError.changedSinceShown) {
            try await repository.restore(copy, replacing: shown)
        }

        _ = try await repository.restore(copy, replacing: repository.ledger())

        #expect(try await repository.ledger().hasSameRows(as: copy))
    }

    @Test("a Movement deleted and brought back as it was is not a change")
    func acceptsAnUndoneDelete() async throws {
        let shown = try await repository.ledger()
        try await tables.execute("UPDATE transactions SET deletedAt = 9, updatedAt = 9 WHERE transactionId = 'mov-1'")
        try await tables.execute(
            "UPDATE transactions SET deletedAt = NULL, updatedAt = 10 WHERE transactionId = 'mov-1'")

        _ = try await repository.restore(copy, replacing: shown)

        #expect(try await repository.ledger().hasSameRows(as: copy))
    }

    @Test("another order of creation is not a change")
    func acceptsAnotherOrder() async throws {
        let shown = try await repository.ledger()
        try await tables.execute("UPDATE categories SET createdAt = 0, updatedAt = 9 WHERE categoryId = 'cat-mascotas'")
        #expect(try await repository.ledger() != shown)

        _ = try await repository.restore(copy, replacing: shown)

        #expect(try await repository.ledger().hasSameRows(as: copy))
    }
}
