import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// The one read of Resumen: a Month with the last ones, the limits, the Categories and the Accounts.
struct GRDBMonthReportRepositoryTests {
    private let december: Month
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let repository: GRDBMonthReportRepository

    init() async throws {
        december = try Month(year: 2026, month: 12)
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        repository = GRDBMonthReportRepository(database: database)
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO accounts (accountId, name, type, currency, createdAt, updatedAt)
                    VALUES ('wallet', 'Yape', 'Wallet', 'PEN', 1, 1)
                    """)
        }
    }

    @Test("the Month, the one before and the span come as Inicio reads them")
    func readsTheMonthLedger() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")
        try await store("taxi", at: "2026-11-27T13:00:00")

        let ledger = try await firstLedger()

        #expect(ledger.monthLedger.listed.map(\.movement.id) == [MovementID("lunch")])
        #expect(ledger.monthLedger.movementsOfMonthBefore.map(\.id) == [MovementID("taxi")])
        #expect(ledger.monthLedger.span?.first == (try Day(year: 2026, month: 11, day: 27)))
    }

    @Test("the earlier Months are the four before the Month before, to their first and last second")
    func readsTheEarlierMonths() async throws {
        try await store("june-last", at: "2026-06-30T23:59:59")
        try await store("july-first", at: "2026-07-01T00:00:00")
        try await store("october-last", at: "2026-10-31T23:59:59")
        try await store("november-first", at: "2026-11-01T00:00:00")

        let earlier = try await firstLedger().earlier

        #expect(Set(earlier.map(\.id.rawValue)) == ["july-first", "october-last"])
    }

    @Test("a deleted Movement is not in an earlier Month")
    func leavesDeletedMovementOut() async throws {
        try await store("old", at: "2026-08-01T12:00:00")
        try await delete("transactions", "transactionId", "old")

        #expect(try await firstLedger().earlier.isEmpty)
    }

    @Test("the live limits come")
    func readsLimits() async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO monthly_limits (month, amount, createdAt, updatedAt, deletedAt)
                    VALUES ('2026-09', 150000, 1, 1, NULL), ('2026-11', NULL, 1, 1, NULL), ('2027-01', 1, 1, 1, 1)
                    """)
        }

        let limits = try await firstLedger().monthLedger.limitChanges

        #expect(limits.map(\.amount?.cents).sorted { ($0 ?? 0) > ($1 ?? 0) } == [150_000, nil])
    }

    @Test("only the live Categories come")
    func readsLiveCategories() async throws {
        try await delete("categories", "categoryId", CategoryID.seededGroceries.rawValue)

        let categories = try await firstLedger().categories

        #expect(!categories.isEmpty)
        #expect(!categories.map(\.id).contains(.seededGroceries))
    }

    @Test("a deleted Account is not among the live ones")
    func readsLiveAccounts() async throws {
        #expect(try await firstLedger().liveAccountIDs.contains(AccountID("wallet")))

        try await delete("accounts", "accountId", "wallet")

        #expect(try await !firstLedger().liveAccountIDs.contains(AccountID("wallet")))
    }

    @Test("a new Movement of an earlier Month gives a new value", .timeLimit(.minutes(1)))
    func followsMovements() async throws {
        let ledger = try await ledger {
            try await store("old", at: "2026-08-01T12:00:00")
        }

        #expect(ledger.earlier.map(\.id) == [MovementID("old")])
    }

    @Test("a new limit gives a new value", .timeLimit(.minutes(1)))
    func followsLimits() async throws {
        let ledger = try await ledger {
            try await database.writer.write { db in
                try db.execute(
                    sql: """
                        INSERT INTO monthly_limits (month, amount, createdAt, updatedAt)
                        VALUES ('2026-12', 180000, 1, 1)
                        """)
            }
        }

        #expect(ledger.monthLedger.limitChanges.map(\.amount?.cents) == [180_000])
    }

    @Test("a renamed Category gives a new value", .timeLimit(.minutes(1)))
    func followsCategories() async throws {
        let ledger = try await ledger {
            try await database.writer.write { db in
                try db.execute(
                    sql: "UPDATE categories SET name = 'Bodega' WHERE categoryId = ?",
                    arguments: [CategoryID.seededGroceries.rawValue])
            }
        }

        #expect(ledger.categories.first { $0.id == .seededGroceries }?.name == "Bodega")
    }

    @Test("a renamed Account gives a new value", .timeLimit(.minutes(1)))
    func followsAccounts() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")

        let ledger = try await ledger {
            try await database.writer.write { db in
                try db.execute(sql: "UPDATE accounts SET name = 'Plin' WHERE accountId = 'wallet'")
            }
        }

        #expect(ledger.monthLedger.listed.map(\.account.name) == ["Plin"])
    }

    private func store(_ id: String, at occurredAt: String) async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO transactions
                    (transactionId, type, amount, occurredAt, categoryId, accountId, createdAt, updatedAt)
                    VALUES (?, 'Spend', 100, ?, ?, 'wallet', 1, 1)
                    """,
                arguments: [id, occurredAt, CategoryID.seededGroceries.rawValue])
        }
    }

    private func delete(_ table: String, _ key: String, _ id: String) async throws {
        try await database.writer.write { db in
            try db.execute(sql: "UPDATE \(table) SET deletedAt = 1 WHERE \(key) = ?", arguments: [id])
        }
    }

    private func firstLedger() async throws -> MonthReportLedger {
        var iterator = repository.ledger(for: december)
            .makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation))
    }

    /// The value that follows `write`, listened for before it happens.
    private func ledger(after write: () async throws -> Void) async throws -> MonthReportLedger {
        var iterator = repository.ledger(for: december)
            .makeAsyncIterator()
        _ = try await iterator.next(isolation: #isolation)
        try await write()
        return try #require(try await iterator.next(isolation: #isolation))
    }
}
