import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// How a Category is created, changed and deleted. `docs/product/categories.md`, "What is stored".
struct GRDBCategoryWriteTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let clock: MovableClock
    private let repository: GRDBCategoryRepository

    init() throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        clock = try MovableClock("2026-12-28T18:45:00Z")
        repository = GRDBCategoryRepository(database: database, clock: clock)
    }

    @Test("a created Category is a row that is not a default, with its name trimmed and both times")
    func createsARow() async throws {
        let created = try await repository.add(pets(" Mascotas "))

        #expect(created.name == "Mascotas")
        #expect(created.createdAt == clock.now)
        let now = clock.now.epochMilliseconds
        #expect(try await row(created.id) == "Mascotas|pets|teal|Spend|0|\(now)|\(now)|-")
    }

    @Test("two creates with the same name at once leave one")
    func createsOneOfTwoAlike() async throws {
        async let first = refusal(adding: "Mascotas")
        async let second = refusal(adding: "Mascotas")

        let refusals = await [first, second]

        #expect(refusals.compactMap(\.self) == [.categoryNameTaken])
        #expect(try await lines("SELECT name FROM categories WHERE name = 'Mascotas'") == ["Mascotas"])
    }

    @Test("a deleted Category created again is another one, with no Movement", .timeLimit(.minutes(1)))
    func startsOverAfterADelete() async throws {
        try await storeMovement(of: .seededGroceries, type: "Spend")
        try await repository.delete(.seededGroceries)

        let new = try await repository.add(pets("Mercado"))

        #expect(new.id != .seededGroceries)
        var iterator = repository.list.makeAsyncIterator()
        let list = try #require(try await iterator.next(isolation: #isolation))
        #expect(list.categories.first { $0.category.id == new.id }?.movements == 0)
    }

    @Test("what is created is answered as it is read back", .timeLimit(.minutes(1)))
    func answersWhatIsStored() async throws {
        let fraction = FixedClock(now: Date(timeIntervalSince1970: 1_798_480_000.000_456_7))
        let repository = GRDBCategoryRepository(database: database, clock: fraction)

        let created = try await repository.add(pets("Mascotas"))

        var iterator = repository.categories.makeAsyncIterator()
        let stored = try #require(try await iterator.next(isolation: #isolation))
        #expect(stored.first { $0.id == created.id } == created)
    }

    @Test("a change writes only what was touched, over what is stored")
    func writesOnlyTheTouched() async throws {
        let pets = try await repository.add(pets("Mascotas"))
        try await execute("UPDATE categories SET icon = 'spaceship' WHERE categoryId = '\(pets.id.rawValue)'")
        let createdAt = clock.now.epochMilliseconds
        try clock.move(to: "2026-12-29T10:00:00Z")

        try await repository.edit(pets.id, with: CategoryChanges(colorID: "red"))

        let now = clock.now.epochMilliseconds
        #expect(try await row(pets.id) == "Mascotas|spaceship|red|Spend|0|\(createdAt)|\(now)|-")
    }

    @Test("a change to a taken name writes nothing")
    func refusesATakenName() async throws {
        let pets = try await repository.add(pets("Mascotas"))
        let before = try await everything()

        await #expect(throws: DomainError.categoryNameTaken) {
            try await repository.edit(pets.id, with: CategoryChanges(name: "comida", colorID: "red"))
        }
        #expect(try await everything() == before)
    }

    @Test("a Category repeated by a copy can change its colour")
    func changesATwin() async throws {
        try await execute(
            """
            INSERT INTO categories (categoryId, name, icon, color, categoryType, createdAt, updatedAt)
            VALUES ('twin', 'Comida', 'food', 'blue', 'Spend', 1, 1)
            """)

        try await repository.edit(CategoryID("twin"), with: CategoryChanges(colorID: "red"))

        #expect(try await lines("SELECT color FROM categories WHERE categoryId = 'twin'") == ["red"])
    }

    @Test("a delete marks the row and leaves its Movements as they are")
    func keepsTheMovements() async throws {
        try await storeMovement(of: .seededGroceries, type: "Spend")
        let before = try await lines("SELECT categoryId || updatedAt || IFNULL(deletedAt, '-') FROM transactions")

        try await repository.delete(.seededGroceries)

        let now = clock.now.epochMilliseconds
        #expect(try await row(.seededGroceries)?.hasSuffix("|\(now)|\(now)") == true)
        let after = try await lines("SELECT categoryId || updatedAt || IFNULL(deletedAt, '-') FROM transactions")
        #expect(after == before)
    }

    @Test("a Category that was deleted is no longer there to change or delete")
    func refusesADeletedOne() async throws {
        try await repository.delete(.seededGroceries)
        let before = try await everything()

        await #expect(throws: DomainError.categoryGone) {
            try await repository.edit(.seededGroceries, with: CategoryChanges(colorID: "red"))
        }
        await #expect(throws: DomainError.categoryGone) { try await repository.delete(.seededGroceries) }
        #expect(try await everything() == before)
    }

    @Test("each write moves the version of the ledger")
    func movesTheVersion() async throws {
        var versions = [try await version()]
        let pets = try await repository.add(pets("Mascotas"))
        versions.append(try await version())
        try clock.move(to: "2026-12-29T10:00:00Z")
        try await repository.edit(pets.id, with: CategoryChanges(colorID: "red"))
        versions.append(try await version())
        try clock.move(to: "2026-12-30T10:00:00Z")
        try await repository.delete(pets.id)
        versions.append(try await version())

        #expect(Set(versions.map { "\($0)" }).count == 4)
    }

    @Test("the list counts live Movements, and the Spends with no Category apart", .timeLimit(.minutes(1)))
    func listsWithCounts() async throws {
        try await storeMovement(of: .seededGroceries, type: "Spend")
        try await storeMovement(of: .seededGroceries, type: "Spend")
        try await storeMovement(of: .seededGroceries, type: "Spend", deletedAt: 5)
        try await storeMovement(of: nil, type: "Spend")
        try await storeMovement(of: nil, type: "Income")
        try await storeMovement(of: nil, type: "Spend", deletedAt: 5)
        let pets = try await repository.add(pets("Mascotas"))
        try await storeMovement(of: pets.id, type: "Spend")
        try await repository.delete(pets.id)

        var iterator = repository.list.makeAsyncIterator()
        let list = try #require(try await iterator.next(isolation: #isolation))

        #expect(list.uncategorizedSpends == 2)
        #expect(list.categories.count == 15)
        #expect(list.categories.first?.category.name == "Mercado")
        #expect(list.categories.first?.movements == 2)
        #expect(list.categories.dropFirst().first?.category.name == "Casa")
    }

    private func pets(_ name: String) -> CategoryDraft {
        CategoryDraft(name: name, iconID: "pets", colorID: "teal", type: .spend)
    }

    private func refusal(adding name: String) async -> DomainError? {
        do {
            _ = try await repository.add(pets(name))
            return nil
        } catch {
            return error
        }
    }

    private func storeMovement(of category: CategoryID?, type: String, deletedAt: Int64? = nil) async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO transactions (transactionId, type, amount, occurredAt, categoryId, accountId,
                        createdAt, updatedAt, deletedAt) VALUES (?, ?, 100, '2026-12-01T10:00:00', ?, ?, 1, 1, ?)
                    """,
                arguments: [
                    UUID().uuidString, type, category?.rawValue, AccountID.seededCash.rawValue, deletedAt,
                ])
        }
    }

    private func row(_ id: CategoryID) async throws -> String? {
        try await database.writer.read { db in
            try String.fetchOne(
                db,
                sql: """
                    SELECT name || '|' || icon || '|' || color || '|' || categoryType || '|' || isDefault || '|'
                        || createdAt || '|' || updatedAt || '|' || IFNULL(deletedAt, '-')
                    FROM categories WHERE categoryId = ?
                    """,
                arguments: [id.rawValue])
        }
    }

    private func everything() async throws -> [String] {
        try await database.writer.read { db in
            try Row.fetchAll(db, sql: "SELECT * FROM categories ORDER BY categoryId").map(\.description)
        }
    }

    private func version() async throws -> LedgerVersion {
        try await database.writer.read { db in try LedgerVersion(reading: db) }
    }

    private func lines(_ sql: String) async throws -> [String] {
        try await database.writer.read { db in try String.fetchAll(db, sql: sql) }
    }

    private func execute(_ sql: String) async throws {
        try await database.writer.write { db in try db.execute(sql: sql) }
    }
}
