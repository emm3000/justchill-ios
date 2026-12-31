import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

struct GRDBPadReadsTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let repository: GRDBMovementRepository

    init() async throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        repository = GRDBMovementRepository(database: database, clock: FixedClock(now: .distantPast))
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO accounts (accountId, name, type, currency, createdAt, updatedAt)
                    VALUES ('wallet', 'Yape', 'Wallet', 'PEN', 1, 1), ('bank', 'BCP', 'Bank', 'PEN', 2, 2)
                    """)
        }
    }

    @Test("each use of a Category carries when the Movement occurred and when it was saved")
    func readsCategoryUses() async throws {
        try await store("lunch", occurredAt: "2026-08-12T13:05:30", savedAt: 1_790_091_000_500)

        let uses = try await categoryUses()

        #expect(
            uses == [
                CategoryUse(
                    categoryID: .seededGroceries,
                    occurredAt: try OccurredAt(year: 2026, month: 8, day: 12, hour: 13, minute: 5, second: 30),
                    savedAt: Date(timeIntervalSince1970: 1_790_091_000.5))
            ])
    }

    @Test("the uses are of both types")
    func readsUsesOfBothTypes() async throws {
        let salary = CategoryID("e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501")
        try await store("lunch")
        try await store("pay", type: "Income", categoryID: salary)

        #expect(Set(try await categoryUses().map(\.categoryID)) == [.seededGroceries, salary])
    }

    @Test("the uses are of any date")
    func readsUsesOfAnyDate() async throws {
        try await store("old", occurredAt: "2015-01-02T09:00:00")
        try await store("late", occurredAt: "2035-01-02T09:00:00")

        #expect(Set(try await categoryUses().map(\.occurredAt.month.year)) == [2015, 2035])
    }

    @Test("an Uncategorized Movement is no use of a Category")
    func leavesUncategorizedOut() async throws {
        try await store("cash", categoryID: nil)

        #expect(try await categoryUses().isEmpty)
    }

    @Test("a deleted Movement is no use of a Category")
    func leavesDeletedMovementOutOfUses() async throws {
        try await store("lunch")
        try await delete("transactions", "transactionId", "lunch")

        #expect(try await categoryUses().isEmpty)
    }

    @Test("a deleted Category has no uses")
    func leavesDeletedCategoryOutOfUses() async throws {
        try await store("lunch")
        try await delete("categories", "categoryId", CategoryID.seededGroceries.rawValue)

        #expect(try await categoryUses().isEmpty)
    }

    @Test("the last used Account is the one of the Movement that occurred latest")
    func readsTheLatestAccount() async throws {
        try await store("later", account: "wallet", occurredAt: "2026-08-13T09:00:00", savedAt: 1)
        try await store("earlier", account: "bank", occurredAt: "2026-08-12T09:00:00", savedAt: 2)

        #expect(try await lastUsedAccountID() == AccountID("wallet"))
    }

    @Test(
        "of two Movements that occurred at once, the Account of the one saved last wins",
        arguments: [("wallet", "bank"), ("bank", "wallet")])
    func breaksATieBySave(savedFirst: String, savedLast: String) async throws {
        try await store("first", account: savedFirst, savedAt: 1)
        try await store("last", account: savedLast, savedAt: 2)

        #expect(try await lastUsedAccountID() == AccountID(savedLast))
    }

    @Test("with no Movement there is no last used Account")
    func readsNoAccountWithoutMovements() async throws {
        #expect(try await lastUsedAccountID() == nil)
    }

    @Test("a deleted Movement does not make its Account the last used one")
    func leavesDeletedMovementOutOfLastUsed() async throws {
        try await store("kept", account: "bank", occurredAt: "2026-08-12T09:00:00")
        try await store("deleted", account: "wallet", occurredAt: "2026-08-13T09:00:00")
        try await delete("transactions", "transactionId", "deleted")

        #expect(try await lastUsedAccountID() == AccountID("bank"))
    }

    @Test("a deleted Account is never read as the last used one")
    func leavesDeletedAccountOut() async throws {
        try await store("lunch", account: "wallet")
        try await delete("accounts", "accountId", "wallet")

        #expect(try await lastUsedAccountID() == nil)
    }

    private func store(
        _ id: String,
        type: String = "Spend",
        account: String = "bank",
        categoryID: CategoryID? = .seededGroceries,
        occurredAt: String = "2026-08-12T09:00:00",
        savedAt: Int64 = 1
    ) async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO transactions
                    (transactionId, type, amount, occurredAt, categoryId, accountId, createdAt, updatedAt)
                    VALUES (?, ?, 100, ?, ?, ?, ?, ?)
                    """,
                arguments: [id, type, occurredAt, categoryID?.rawValue, account, savedAt, savedAt])
        }
    }

    private func delete(_ table: String, _ key: String, _ id: String) async throws {
        try await database.writer.write { db in
            try db.execute(sql: "UPDATE \(table) SET deletedAt = 1 WHERE \(key) = ?", arguments: [id])
        }
    }

    private func categoryUses() async throws -> [CategoryUse] {
        var iterator = repository.categoryUses
            .makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation))
    }

    private func lastUsedAccountID() async throws -> AccountID? {
        var iterator = repository.lastUsedAccountID
            .makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation))
    }
}
