import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// The read behind Buscar, on a real database. The rules are in `FoundMovementsTests`.
@Suite(.timeLimit(.minutes(1)))
struct GRDBFoundMovementsTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let repository: GRDBMovementRepository

    init() async throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        repository = GRDBMovementRepository(database: database, clock: FixedClock(now: SearchExample.noon))
    }

    @Test("it looks in every Month, and each Movement comes with its Category and its Account")
    func readsEveryMonth() async throws {
        try await add("new", "taxi", on: "2026-12-27")
        try await add("old", "taxi", on: "2019-01-01")

        let found = try await firstFound(MovementFilter(word: FilterWord("taxi")))

        let listed = found.months.flatMap(\.movements)
        #expect(listed.map(\.movement.id.rawValue) == ["new", "old"])
        #expect(listed.map(\.category?.name) == ["Mercado", "Mercado"])
        #expect(listed.map(\.account.name) == ["Efectivo", "Efectivo"])
    }

    @Test("a deleted Movement is not found")
    func skipsDeleted() async throws {
        try await add("gone", "taxi", on: "2026-12-27")
        _ = try await repository.delete(MovementID("gone"))

        #expect(try await firstFound(MovementFilter(word: FilterWord("taxi"))).total == nil)
    }

    @Test("the name of a deleted Category finds nothing, and it leaves the filter")
    func skipsDeletedCategory() async throws {
        try await add("lunch", "", on: "2026-12-27")
        let categories = GRDBCategoryRepository(database: database, clock: FixedClock(now: SearchExample.noon))
        try await categories.delete(.seededGroceries)

        let byName = try await firstFound(MovementFilter(word: FilterWord("mercado")))
        let byCategory = try await firstFound(
            MovementFilter(word: FilterWord("1"), categoryIDs: [.seededGroceries]))

        #expect(byName.total == nil)
        #expect(byCategory.filter.categoryIDs.isEmpty)
        #expect(byCategory.count == 1)
    }

    @Test("what is found follows a change, a delete and its undo")
    func followsLedger() async throws {
        try await add("4", "taxi", on: "2026-11-06")
        var iterator = repository.found(by: MovementFilter(word: FilterWord("taxi"))).makeAsyncIterator()
        _ = try await iterator.next(isolation: #isolation)

        var change = MovementChange()
        change.amount = try Amount(cents: 3_000)
        try await repository.save(change, to: MovementID("4"), today: SearchExample.today)
        #expect(try await iterator.next(isolation: #isolation)?.total == .spent(try Amount(cents: 3_000)))

        let deleted = try await repository.delete(MovementID("4"))
        #expect(try await iterator.next(isolation: #isolation)?.total == .some(nil))

        try await repository.undoDeleting(deleted)
        #expect(try await iterator.next(isolation: #isolation)?.total == .spent(try Amount(cents: 3_000)))
    }

    @Test("a new name of a Category arrives by itself")
    func followsCategoryName() async throws {
        try await add("lunch", "", on: "2026-12-27")
        var iterator = repository.found(by: MovementFilter(categoryIDs: [.seededGroceries])).makeAsyncIterator()
        _ = try await iterator.next(isolation: #isolation)

        let categories = GRDBCategoryRepository(database: database, clock: FixedClock(now: SearchExample.noon))
        try await categories.edit(.seededGroceries, with: CategoryChanges(name: "Bodega"))

        #expect(try await iterator.next(isolation: #isolation)?.categories.map(\.name) == ["Bodega"])
    }

    @Test("ten thousand stored Movements are read and searched, and the most that is shown comes back")
    func readsLongLedger() async throws {
        try await database.writer.write { db in
            for number in 1...10_000 {
                try db.execute(
                    sql: """
                        INSERT INTO transactions
                        (transactionId, type, amount, description, occurredAt, categoryId, accountId, createdAt, updatedAt)
                        VALUES (?, 'Spend', 100, 'Almuerzo con Ana en el centro', '2026-12-01T12:00:00', ?, ?, 1, 1)
                        """,
                    arguments: ["\(number)", CategoryID.seededGroceries.rawValue, AccountID.seededCash.rawValue])
            }
        }
        let clock = ContinuousClock()
        let start = clock.now

        let found = try await firstFound(MovementFilter(word: FilterWord("almuerzo")))

        print("Read and searched 10,000 stored Movements in \(clock.now - start)")
        #expect(found.count == FoundMovements.most)
    }

    private func add(_ id: String, _ note: String, on day: String) async throws {
        try await repository.add(
            Movement(
                id: MovementID(id), type: .spend, amount: try Amount(cents: 100), description: note,
                occurredAt: try .fixture(day), accountID: .seededCash, categoryID: .seededGroceries))
    }

    private func firstFound(_ filter: MovementFilter) async throws -> FoundMovements {
        var iterator = repository.found(by: filter).makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation))
    }
}
