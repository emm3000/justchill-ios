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

    init() throws {
        august = try Month(year: 2026, month: 8)
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        let clock: FixedClock = FixedClock(now: Date(timeIntervalSince1970: 1_790_091_000.25))
        repository = GRDBMovementRepository(database: database, clock: clock)
    }

    @Test("refuses a Spend filed under an Income category and stores nothing")
    func refusesSpendUnderIncomeCategory() async throws {
        let spendUnderIncome: Movement = try makeMovement(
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

        let stored: StoredColumns? = try await database.writer.read { (db: Database) throws -> StoredColumns? in
            try Row.fetchOne(
                db,
                sql: "SELECT occurredAt, createdAt, updatedAt FROM transactions WHERE transactionId = 'stamped'"
            )
            .map { (row: Row) -> StoredColumns in
                StoredColumns(
                    occurredAt: row["occurredAt"], createdAt: row["createdAt"], updatedAt: row["updatedAt"])
            }
        }

        #expect(
            stored
                == StoredColumns(
                    occurredAt: "2026-08-05T07:08:09", createdAt: 1_790_091_000_250, updatedAt: 1_790_091_000_250))
    }

    @Test("adding an id that is already stored writes nothing")
    func addsOnce() async throws {
        let noon = try OccurredAt(year: 2026, month: 8, day: 12, hour: 12, minute: 0, second: 0)
        let later = try OccurredAt(year: 2026, month: 8, day: 13, hour: 12, minute: 0, second: 0)
        try await repository.add(makeMovement("lunch", occurredAt: noon))

        try await repository.add(makeMovement("lunch", occurredAt: later))

        #expect(try await augustMovements().map(\.occurredAt) == [noon])
    }

    @Test("adding the id of a deleted movement leaves it deleted")
    func keepsDeletedRowDeleted() async throws {
        let noon = try OccurredAt(year: 2026, month: 8, day: 12, hour: 12, minute: 0, second: 0)
        try await repository.add(makeMovement("lunch", occurredAt: noon))
        try await database.writer.write { db in
            try db.execute(sql: "UPDATE transactions SET deletedAt = 1790091000250 WHERE transactionId = 'lunch'")
        }

        try await repository.add(makeMovement("lunch", occurredAt: noon))

        #expect(try await augustMovements().isEmpty)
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
        var iterator: any AsyncIteratorProtocol<MonthLedger, DomainError> = repository.ledger(for: august)
            .makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation)).listed.map(\.movement)
    }
}
