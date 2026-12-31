import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// Reading, changing and deleting one stored Movement. `docs/product/edit-movement.md`, "What is stored".
@Suite(.timeLimit(.minutes(1)))
struct GRDBMovementChangeTests {
    private static let savedAt: Int64 = 1_798_400_000_000
    private static let changedAt: Int64 = 1_798_400_300_000

    private let today: Day
    private let lunch: Movement
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    /// The clock of the first save, and that of what comes after.
    private let repository: GRDBMovementRepository
    private let laterRepository: GRDBMovementRepository

    init() async throws {
        today = try Day(year: 2026, month: 12, day: 28)
        lunch = Movement(
            id: MovementID("lunch"),
            type: .spend,
            amount: try Amount(cents: 1_800),
            description: "Almuerzo",
            occurredAt: try OccurredAt(year: 2026, month: 12, day: 27, hour: 13, minute: 45, second: 10),
            accountID: .seededCash,
            categoryID: .seededGroceries
        )
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        repository = GRDBMovementRepository(
            database: database, clock: FixedClock(now: Date(epochMilliseconds: Self.savedAt)))
        laterRepository = GRDBMovementRepository(
            database: database, clock: FixedClock(now: Date(epochMilliseconds: Self.changedAt)))
        try await repository.add(lunch)
    }

    @Test("a Movement is read alone, also when its Account and its Category were deleted")
    func readsWithDeletedLinks() async throws {
        try await execute("UPDATE accounts SET deletedAt = 1")
        try await execute("UPDATE categories SET deletedAt = 1")

        #expect(try await readLunch() == lunch)
    }

    @Test("a Movement that is not stored reads as nothing")
    func readsNothing() async throws {
        var movements = repository.movement(MovementID("dinner")).makeAsyncIterator()

        #expect(try await movements.next(isolation: #isolation) == .some(nil))
    }

    @Test("whoever reads a Movement is told that it was deleted")
    func followsDelete() async throws {
        var movements = repository.movement(lunch.id).makeAsyncIterator()
        try #require(try await movements.next(isolation: #isolation) == lunch)

        _ = try await laterRepository.delete(lunch.id)

        #expect(try await movements.next(isolation: #isolation) == .some(nil))
    }

    @Test("a save writes the changed value and updatedAt, and leaves every other column as it was")
    func savesOnlyWhatChanged() async throws {
        var expected = try await lunchRow()
        expected["amount"] = 2_500.databaseValue
        expected["updatedAt"] = Self.changedAt.databaseValue

        try await laterRepository.save(change { $0.amount = try Amount(cents: 2_500) }, to: lunch.id, today: today)

        #expect(try await lunchRow() == expected)
    }

    @Test("a save of every value writes them all, the type with the Category")
    func savesEveryValue() async throws {
        try await execute(
            "INSERT INTO accounts (accountId, name, updatedAt, createdAt) VALUES ('yape', 'Yape', 1, 1)")
        let everything = try change {
            $0.amount = try Amount(cents: 320_050)
            $0.filing = MovementChange.Filing(type: .income, categoryID: .seededSalary)
            $0.accountID = AccountID("yape")
            $0.day = try Day(year: 2026, month: 11, day: 22)
            $0.note = Note("Sueldo")
        }

        try await laterRepository.save(everything, to: lunch.id, today: today)

        #expect(
            try await readLunch()
                == Movement(
                    id: lunch.id,
                    type: .income,
                    amount: Amount(cents: 320_050),
                    description: "Sueldo",
                    occurredAt: OccurredAt(year: 2026, month: 11, day: 22, hour: 13, minute: 45, second: 10),
                    accountID: AccountID("yape"),
                    categoryID: .seededSalary
                ))
    }

    @Test("a save with what is already stored writes nothing")
    func savesNoChange() async throws {
        let before = try await lunchRow()

        try await laterRepository.save(change { $0.amount = lunch.amount }, to: lunch.id, today: today)

        #expect(try await lunchRow() == before)
    }

    @Test("a save goes over what is stored at that moment, so a change made elsewhere survives")
    func keepsChangeMadeElsewhere() async throws {
        try await execute("UPDATE transactions SET description = 'Cena'")

        try await laterRepository.save(change { $0.amount = try Amount(cents: 2_500) }, to: lunch.id, today: today)

        let saved = try #require(try await readLunch())
        #expect(saved.description == "Cena")
        #expect(try saved.amount == Amount(cents: 2_500))
    }

    @Test("saving another value keeps the link to a deleted Category")
    func keepsDeletedCategory() async throws {
        try await execute("UPDATE categories SET deletedAt = 1")

        try await laterRepository.save(change { $0.amount = try Amount(cents: 2_000) }, to: lunch.id, today: today)

        #expect(try await readLunch()?.categoryID == .seededGroceries)
    }

    @Test("saving it without Category clears the link to a deleted one")
    func clearsDeletedCategory() async throws {
        try await execute("UPDATE categories SET deletedAt = 1")
        let withoutCategory = change { $0.filing = MovementChange.Filing(type: .spend, categoryID: nil) }

        try await laterRepository.save(withoutCategory, to: lunch.id, today: today)

        let saved = try #require(try await readLunch())
        #expect(saved.categoryID == nil)
    }

    @Test("a save that is refused writes nothing")
    func refusesDayAfterToday() async throws {
        let before = try await lunchRow()
        let tomorrow = try change {
            $0.amount = try Amount(cents: 2_500)
            $0.day = try Day(year: 2026, month: 12, day: 29)
        }

        await #expect(throws: DomainError.occurredAfterToday) {
            try await laterRepository.save(tomorrow, to: lunch.id, today: today)
        }
        #expect(try await lunchRow() == before)
    }

    @Test("a delete marks the row with one time, and leaves every other column as it was")
    func marksDeleted() async throws {
        var expected = try await lunchRow()
        expected["deletedAt"] = Self.changedAt.databaseValue
        expected["updatedAt"] = Self.changedAt.databaseValue

        _ = try await laterRepository.delete(lunch.id)

        #expect(try await lunchRow() == expected)
    }

    @Test("a deleted Movement takes no change and no second delete")
    func refusesDeleted() async throws {
        _ = try await repository.delete(lunch.id)
        let deleted = try await lunchRow()

        await #expect(throws: DomainError.movementNotFound) {
            try await laterRepository.save(change { $0.note = Note("Cena") }, to: lunch.id, today: today)
        }
        await #expect(throws: DomainError.movementNotFound) {
            _ = try await laterRepository.delete(lunch.id)
        }
        #expect(try await lunchRow() == deleted)
    }

    @Test("a Movement that was changed is no longer replaced by its pad")
    func countsAsTouched() async throws {
        try await laterRepository.save(change { $0.note = Note("Cena") }, to: lunch.id, today: today)

        await #expect(throws: DomainError.alreadyNoted) {
            try await laterRepository.add(lunch)
        }
        #expect(try await readLunch()?.description == "Cena")
    }

    private func change(_ edit: (inout MovementChange) throws -> Void) rethrows -> MovementChange {
        var change = MovementChange()
        try edit(&change)
        return change
    }

    private func readLunch() async throws -> Movement? {
        var movements = repository.movement(lunch.id).makeAsyncIterator()
        return try #require(try await movements.next(isolation: #isolation))
    }

    private func lunchRow() async throws -> [String: DatabaseValue] {
        try await database.writer.read { db in
            let row = try Row.fetchOne(db, sql: "SELECT * FROM transactions WHERE transactionId = 'lunch'")
            return Dictionary(uniqueKeysWithValues: try #require(row).map { ($0, $1) })
        }
    }

    private func execute(_ sql: String) async throws {
        try await database.writer.write { db in try db.execute(sql: sql) }
    }
}
