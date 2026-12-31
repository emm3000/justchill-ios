import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Synchronization
import Testing

@testable import CoreDatabase

/// A Restore that stops half way leaves the phone as it was. `docs/product/copies.md`, "What a Restore writes".
struct GRDBRestoreFailureTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let tables: LedgerTables
    private let repository: GRDBSnapshotRepository
    private var copy: EditableLedger

    init() async throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        tables = LedgerTables(database: database)
        repository = GRDBSnapshotRepository(database: database, clock: try FixedClock("2026-12-28T18:45:00Z"))
        copy = try EditableLedger.example()
        try await tables.storePhoneInUse()
    }

    /// Where a trigger stops the write, as a full disk would.
    struct Stop: CustomTestStringConvertible, Sendable {
        let step: String
        let trigger: String

        var testDescription: String { "\(step): \(trigger)" }

        static let all =
            LedgerTables.ids.keys.sorted().map { table in
                Stop(
                    step: "step 3",
                    trigger: "UPDATE ON \(table) WHEN OLD.deletedAt IS NULL AND NEW.deletedAt IS NOT NULL")
            } + [
                Stop(
                    step: "step 4",
                    trigger: "UPDATE ON transactions WHEN OLD.categoryId IS NOT NULL AND NEW.categoryId IS NULL"),
                Stop(step: "step 5, second Account", trigger: "INSERT ON accounts WHEN NEW.accountId = 'acc-yape'"),
                Stop(
                    step: "step 5, third Category", trigger: "INSERT ON categories WHEN NEW.categoryId = 'cat-mascotas'"
                ),
                Stop(
                    step: "step 5, third Movement", trigger: "INSERT ON transactions WHEN NEW.transactionId = 'mov-3'"),
                Stop(step: "step 5, second Loan", trigger: "INSERT ON loans WHEN NEW.loanId = 'loan-rosa'"),
                Stop(step: "step 5, second Payment", trigger: "INSERT ON loan_payments WHEN NEW.paymentId = 'pay-2'"),
                Stop(step: "step 5, last limit", trigger: "INSERT ON monthly_limits WHEN NEW.month = '2026-12'"),
            ]
    }

    @Test("a failure at any step, or between two rows of a list, leaves everything as it was", arguments: Stop.all)
    func leavesEverything(stop: Stop) async throws {
        let shown = try await repository.ledger()
        let before = try await tables.everything()
        try await tables.execute("CREATE TRIGGER stop BEFORE \(stop.trigger) BEGIN SELECT RAISE(ABORT, 'stop'); END")

        await #expect(throws: DomainError.storageFailure) {
            try await repository.restore(copy.ledger, replacing: shown)
        }

        #expect(try await tables.everything() == before)
        // The same Restore lands once nothing stops it, so it was the trigger that failed it.
        try await tables.execute("DROP TRIGGER stop")
        _ = try await repository.restore(copy.ledger, replacing: shown)
        #expect(try await repository.ledger().hasSameRows(as: copy.ledger))
    }

    @Test("a phone whose ledger cannot be read is not replaced")
    func refusesAnUnreadableLedger() async throws {
        let shown = try await repository.ledger()
        try await tables.execute("UPDATE accounts SET type = 'Gold' WHERE accountId = 'acc-interbank'")
        let before = try await tables.everything()

        await #expect(throws: DomainError.storageFailure) {
            try await repository.restore(copy.ledger, replacing: shown)
        }

        #expect(try await tables.everything() == before)
    }

    /// The database keeps an id up to its first NUL, so these two are the same there. The reader lets none through.
    @Test("two rows that would share one id are refused, not joined")
    mutating func refusesToJoinRows() async throws {
        for id in ["acc\0a", "acc\0b"] {
            copy.accounts.append(Account(id: AccountID(id), name: "Otra", type: .cash))
        }
        let ledger = copy.ledger
        let shown = try await repository.ledger()
        let before = try await tables.everything()

        await #expect(throws: DomainError.storageFailure) {
            try await repository.restore(ledger, replacing: shown)
        }

        #expect(try await tables.everything() == before)
    }

    @Test("closed by the system half way, the app opens with the ledger as it was", .timeLimit(.minutes(1)))
    mutating func survivesAClosedApp() async throws {
        // More than the memory below holds, so SQLite writes to the disk before the transaction ends.
        copy.movements += (1...3_000).map { number in
            Movement(
                id: MovementID("more-\(number)"), type: .spend, amount: copy.movements[0].amount, description: "",
                occurredAt: copy.movements[0].occurredAt, accountID: copy.accounts[0].id, categoryID: nil)
        }
        let shown = try await repository.ledger()
        let before = try await tables.everything()
        let folder = directory.url
        let moment = try TemporaryDirectory()
        try await tables.execute("PRAGMA cache_size = 10; PRAGMA cache_spill = 10")
        let sizeBefore = try writeAheadLogSize(in: folder)
        try await onLastRow {
            for name in ["justchill.sqlite", "justchill.sqlite-wal"] {
                try FileManager.default.copyItem(
                    at: folder.appending(path: name), to: moment.url.appending(path: name))
            }
        }

        _ = try await repository.restore(copy.ledger, replacing: shown)

        #expect(try writeAheadLogSize(in: moment.url) > sizeBefore, "part of the Restore was on the disk")
        let reopened = try AppDatabase.open(at: moment.databaseURL)
        #expect(try await LedgerTables(database: reopened).everything() == before)
    }

    @Test("once it began to write, leaving the page does not stop it", .timeLimit(.minutes(1)))
    func finishesWhenCancelled() async throws {
        let shown = try await repository.ledger()
        let restoring = Mutex<Task<LedgerCounts, any Error>?>(nil)
        let isStored = DispatchSemaphore(value: 0)
        try await onLastRow {
            isStored.wait()
            restoring.withLock { $0?.cancel() }
        }

        let task = Task { [repository, copy] in try await repository.restore(copy.ledger, replacing: shown) }
        restoring.withLock { $0 = task }
        isStored.signal()

        #expect(try await task.value == copy.ledger.counts)
        #expect(task.isCancelled)
        #expect(try await repository.ledger().hasSameRows(as: copy.ledger))
    }

    @Test("asked by a page that was already left, it writes nothing")
    func writesNothingWhenAlreadyCancelled() async throws {
        let shown = try await repository.ledger()
        let before = try await tables.everything()

        let task = Task { [repository, copy] in
            withUnsafeCurrentTask { $0?.cancel() }
            _ = try await repository.restore(copy.ledger, replacing: shown)
        }

        await #expect(throws: DomainError.storageFailure) { try await task.value }
        #expect(try await tables.everything() == before)
    }

    /// Runs `action` inside the transaction, when all is written but the last limit.
    private func onLastRow(_ action: @escaping @Sendable () throws -> Void) async throws {
        try await database.writer.write { db in
            db.add(
                function: DatabaseFunction("onLastRow", argumentCount: 0) { _ in
                    try action()
                    return nil
                })
            try db.execute(
                sql: """
                    CREATE TEMP TRIGGER last_row BEFORE INSERT ON monthly_limits WHEN NEW.month = '2026-12'
                    BEGIN SELECT onLastRow(); END
                    """)
        }
    }

    private func writeAheadLogSize(in folder: URL) throws -> Int {
        let url = folder.appending(path: "justchill.sqlite-wal")
        return try #require(try url.resourceValues(forKeys: [.fileSizeKey]).fileSize)
    }
}
