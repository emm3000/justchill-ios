import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

struct GRDBMovementRepositoryTests {
    private struct StoredColumns: Equatable {
        let occurredAt: String
        let createdAt: Int64
        let updatedAt: Int64
    }

    private let august: Month
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let repository: GRDBMovementRepository
    /// The same database, a few minutes after.
    private let laterRepository: GRDBMovementRepository

    init() throws {
        august = try Month(year: 2026, month: 8)
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        let clock = FixedClock(now: Date(timeIntervalSince1970: 1_790_091_000.25))
        repository = GRDBMovementRepository(database: database, clock: clock)
        laterRepository = GRDBMovementRepository(
            database: database, clock: FixedClock(now: Date(timeIntervalSince1970: 1_790_091_300)))
    }

    @Test("refuses a Spend filed under an Income category and stores nothing")
    func refusesSpendUnderIncomeCategory() async throws {
        let spendUnderIncome = try makeMovement(
            "mismatched",
            occurredAt: OccurredAt(year: 2026, month: 8, day: 12, hour: 9, minute: 0, second: 0),
            categoryID: CategoryID.seededSalary
        )

        await #expect(throws: DomainError.storageFailure) {
            try await repository.add(spendUnderIncome)
        }
        #expect(try await augustMovements().isEmpty)
    }

    @Test("a Movement reads back as it was added")
    func readsBackWhatWasAdded() async throws {
        let lunch = try makeMovement(
            "lunch",
            occurredAt: OccurredAt(year: 2026, month: 8, day: 14, hour: 13, minute: 5, second: 30),
            categoryID: CategoryID.seededGroceries
        )

        try await repository.add(lunch)

        #expect(try await augustMovements() == [lunch])
    }

    @Test("stores occurredAt as zone-less text and stamps createdAt and updatedAt with the clock's epoch ms")
    func storesTextAndEpochMilliseconds() async throws {
        try await repository.add(
            makeMovement("stamped", occurredAt: OccurredAt(year: 2026, month: 8, day: 5, hour: 7, minute: 8, second: 9))
        )

        #expect(
            try await storedColumns(of: "stamped")
                == StoredColumns(
                    occurredAt: "2026-08-05T07:08:09", createdAt: 1_790_091_000_250, updatedAt: 1_790_091_000_250))
    }

    @Test("adding again a Movement that nobody has touched replaces it whole")
    func replacesUntouched() async throws {
        let noon = try OccurredAt(year: 2026, month: 8, day: 12, hour: 12, minute: 0, second: 0)
        let later = try OccurredAt(year: 2026, month: 8, day: 13, hour: 12, minute: 5, second: 0)
        try await repository.add(makeMovement("lunch", occurredAt: noon, categoryID: .seededGroceries))
        let corrected = Movement(
            id: MovementID("lunch"),
            type: .income,
            amount: try Amount(cents: 2_000),
            description: "Vuelto",
            occurredAt: later,
            accountID: AccountID.seededCash,
            categoryID: .seededSalary
        )

        try await laterRepository.add(corrected)

        #expect(try await augustMovements() == [corrected])
    }

    @Test("a Movement that is replaced counts as saved at that moment")
    func stampsReplacement() async throws {
        let noon = try OccurredAt(year: 2026, month: 8, day: 12, hour: 12, minute: 0, second: 0)
        try await repository.add(makeMovement("lunch", occurredAt: noon))

        try await laterRepository.add(makeMovement("lunch", occurredAt: noon))

        #expect(
            try await storedColumns(of: "lunch")
                == StoredColumns(
                    occurredAt: "2026-08-12T12:00:00", createdAt: 1_790_091_300_000, updatedAt: 1_790_091_300_000))
    }

    @Test("adding again a Movement that was changed since is refused, and it stays as it was")
    func refusesChanged() async throws {
        let noon = try OccurredAt(year: 2026, month: 8, day: 12, hour: 12, minute: 0, second: 0)
        let lunch = try makeMovement("lunch", occurredAt: noon)
        try await repository.add(lunch)
        try await database.writer.write { db in
            try db.execute(sql: "UPDATE transactions SET updatedAt = updatedAt + 1 WHERE transactionId = 'lunch'")
        }

        await #expect(throws: DomainError.alreadyNoted) {
            try await laterRepository.add(makeMovement("lunch", occurredAt: noon, categoryID: .seededGroceries))
        }
        #expect(try await augustMovements() == [lunch])
    }

    @Test("adding again a Movement that was deleted since is refused, and it stays deleted")
    func refusesDeleted() async throws {
        let noon = try OccurredAt(year: 2026, month: 8, day: 12, hour: 12, minute: 0, second: 0)
        try await repository.add(makeMovement("lunch", occurredAt: noon))
        try await database.writer.write { db in
            try db.execute(sql: "UPDATE transactions SET deletedAt = updatedAt WHERE transactionId = 'lunch'")
        }

        await #expect(throws: DomainError.alreadyNoted) {
            try await laterRepository.add(makeMovement("lunch", occurredAt: noon))
        }
        #expect(try await augustMovements().isEmpty)
    }

    private func storedColumns(of movementID: String) async throws -> StoredColumns? {
        try await database.writer.read { db in
            try Row.fetchOne(
                db,
                sql: "SELECT occurredAt, createdAt, updatedAt FROM transactions WHERE transactionId = ?",
                arguments: [movementID]
            )
            .map { row in
                StoredColumns(
                    occurredAt: row["occurredAt"], createdAt: row["createdAt"], updatedAt: row["updatedAt"])
            }
        }
    }

    private func makeMovement(
        _ id: String,
        occurredAt: OccurredAt,
        categoryID: CategoryID? = nil
    ) throws -> Movement {
        Movement(
            id: MovementID(id),
            type: .spend,
            amount: try Amount(cents: 1_250),
            description: "Almuerzo",
            occurredAt: occurredAt,
            accountID: AccountID.seededCash,
            categoryID: categoryID
        )
    }

    private func augustMovements() async throws -> [Movement] {
        var iterator = repository.ledger(for: august)
            .makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation)).listed.map(\.movement)
    }
}
