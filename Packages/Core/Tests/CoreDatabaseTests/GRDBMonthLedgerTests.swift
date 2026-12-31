import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// The one read of a Month: its Movements, the ones of the Month before and the span of the ledger.
struct GRDBMonthLedgerTests {
    private let december: Month
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let repository: GRDBMovementRepository

    init() async throws {
        december = try Month(year: 2026, month: 12)
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        repository = GRDBMovementRepository(database: database, clock: FixedClock(now: .distantPast))
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO accounts (accountId, name, type, currency, createdAt, updatedAt)
                    VALUES ('wallet', 'Yape', 'Wallet', 'PEN', 1, 1)
                    """)
        }
    }

    @Test("a Movement comes with its Category")
    func readsCategory() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")

        let listed = try await firstLedger().listed

        #expect(listed.map { $0.category?.name } == ["Mercado"])
    }

    @Test("a Movement comes with its Account")
    func readsAccount() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")

        let listed = try await firstLedger().listed

        #expect(listed.map(\.account) == [Account(id: AccountID("wallet"), name: "Yape", type: .wallet)])
    }

    @Test("a deleted Movement is in neither Month")
    func leavesDeletedMovementOut() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")
        try await store("taxi", at: "2026-11-27T13:00:00")
        try await delete("transactions", "transactionId", "lunch")
        try await delete("transactions", "transactionId", "taxi")

        let ledger = try await firstLedger()

        #expect(ledger.listed.isEmpty)
        #expect(ledger.movementsOfMonthBefore.isEmpty)
    }

    @Test("a Movement whose Category was deleted comes with none")
    func dropsDeletedCategory() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")
        try await delete("categories", "categoryId", CategoryID.seededGroceries.rawValue)

        let listed = try await firstLedger().listed

        #expect(listed.map(\.movement.id) == [MovementID("lunch")])
        #expect(listed.map(\.category) == [nil])
    }

    @Test("the name of a deleted Account still comes")
    func keepsDeletedAccount() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")
        try await delete("accounts", "accountId", "wallet")

        let listed = try await firstLedger().listed

        #expect(listed.map(\.account.name) == ["Yape"])
    }

    @Test("30 Nov 23:59:59 belongs to the Month before")
    func endsTheMonthBefore() async throws {
        try await store("november-last", at: "2026-11-30T23:59:59")

        let ledger = try await firstLedger()

        #expect(ledger.listed.isEmpty)
        #expect(ledger.movementsOfMonthBefore.map(\.id) == [MovementID("november-last")])
    }

    @Test("1 Dec 00:00:00 belongs to the Month")
    func startsTheMonth() async throws {
        try await store("december-first", at: "2026-12-01T00:00:00")

        let ledger = try await firstLedger()

        #expect(ledger.listed.map(\.movement.id) == [MovementID("december-first")])
        #expect(ledger.movementsOfMonthBefore.isEmpty)
    }

    @Test("the Month stops at its last second")
    func stopsAtTheEndOfTheMonth() async throws {
        try await store("december-last", at: "2026-12-31T23:59:59")
        try await store("january-first", at: "2027-01-01T00:00:00")

        let listed = try await firstLedger().listed

        #expect(listed.map(\.movement.id) == [MovementID("december-last")])
    }

    @Test("the Month before starts at its first second")
    func startsTheMonthBefore() async throws {
        try await store("october-last", at: "2026-10-31T23:59:59")
        try await store("november-first", at: "2026-11-01T00:00:00")

        let movementsOfMonthBefore = try await firstLedger().movementsOfMonthBefore

        #expect(movementsOfMonthBefore.map(\.id) == [MovementID("november-first")])
    }

    @Test("the span covers the whole ledger, far beyond the Month")
    func spansTheWholeLedger() async throws {
        try await store("first", at: "2025-01-15T09:00:00")
        try await store("last", at: "2027-03-02T09:00:00")

        let span = try await firstLedger().span

        let first = try Day(year: 2025, month: 1, day: 15)
        let last = try Day(year: 2027, month: 3, day: 2)
        #expect(span == LedgerSpan(first: first, last: last))
    }

    @Test("an empty Month of a ledger with Movements still has a span")
    func spansWithAnEmptyMonth() async throws {
        try await store("old", at: "2025-01-15T09:00:00")

        let ledger = try await firstLedger()

        #expect(ledger.listed.isEmpty)
        #expect(ledger.span != nil)
    }

    @Test("a ledger whose only Movement is deleted has no span")
    func hasNoSpanWithoutLiveMovements() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")
        try await delete("transactions", "transactionId", "lunch")

        #expect(try await firstLedger().span == nil)
    }

    @Test("a Loan does not count as something noted")
    func ignoresLoans() async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO loans
                    (loanId, direction, personName, personKey, principal, totalDue, lentAt, createdAt, updatedAt)
                    VALUES ('loan', 'Lent', 'Ana', 'ana', 100, 100, '2026-12-27T13:00:00', 1, 1)
                    """)
        }

        #expect(try await firstLedger().span == nil)
    }

    @Test(
        "a write in the Month before arrives as one value that carries the new comparison data", .timeLimit(.minutes(1))
    )
    func readsTheMonthBeforeTogether() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")
        var iterator = repository.ledger(for: december)
            .makeAsyncIterator()
        _ = try await iterator.next(isolation: #isolation)

        try await repository.add(
            Movement(
                id: MovementID("taxi"),
                type: .spend,
                amount: try Amount(cents: 100),
                description: "",
                occurredAt: try OccurredAt(year: 2026, month: 11, day: 27, hour: 9, minute: 0, second: 0),
                accountID: AccountID("wallet"),
                categoryID: nil
            ))
        let ledger = try #require(try await iterator.next(isolation: #isolation))

        #expect(ledger.listed.map(\.movement.id) == [MovementID("lunch")])
        #expect(ledger.movementsOfMonthBefore.map(\.id) == [MovementID("taxi")])
        #expect(ledger.span?.first == (try Day(year: 2026, month: 11, day: 27)))
    }

    @Test("the live limits come with the Month")
    func readsLimits() async throws {
        try await storeLimits("('2026-09', 150000, 1, 1, NULL), ('2026-11', NULL, 1, 1, NULL), ('2027-01', 1, 1, 1, 1)")

        let limits = try await firstLedger().limitChanges

        #expect(Set(limits.map(\.month.number)) == [9, 11])
    }

    @Test("a limit set while a Month is read arrives as one value with its Movements", .timeLimit(.minutes(1)))
    func readsTheLimitTogether() async throws {
        try await store("lunch", at: "2026-12-27T13:00:00")
        var iterator = repository.ledger(for: december)
            .makeAsyncIterator()
        _ = try await iterator.next(isolation: #isolation)

        try await storeLimits("('2026-12', 180000, 1, 1, NULL)")
        let ledger = try #require(try await iterator.next(isolation: #isolation))

        #expect(ledger.limit?.cents == 180_000)
        #expect(ledger.listed.map(\.movement.id) == [MovementID("lunch")])
    }

    private func storeLimits(_ rows: String) async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: "INSERT INTO monthly_limits (month, amount, createdAt, updatedAt, deletedAt) VALUES \(rows)")
        }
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

    private func firstLedger() async throws -> MonthLedger {
        var iterator = repository.ledger(for: december)
            .makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation))
    }
}
