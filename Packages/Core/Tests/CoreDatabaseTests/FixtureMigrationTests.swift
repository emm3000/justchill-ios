import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

struct FixtureMigrationTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase

    init() throws {
        let fixture = try #require(
            Bundle.module.url(forResource: "v1", withExtension: "sqlite", subdirectory: "Fixtures"))
        directory = try TemporaryDirectory()
        try FileManager.default.copyItem(at: fixture, to: directory.databaseURL)
        database = try AppDatabase.open(at: directory.databaseURL)
    }

    @Test("brings the v1 fixture to the latest migration")
    func reachesLatestMigration() throws {
        let applied = try database.writer.read { db in try DatabaseMigrator.app.appliedMigrations(db) }

        #expect(applied == DatabaseMigrator.app.migrations)
    }

    @Test("keeps the seeded Categories of the v1 fixture")
    func keepsSeededCategories() throws {
        let seeded = try database.writer.read { db in try SeededCategory.stored(in: db) }

        #expect(seeded == SeededCategory.inCreationOrder)
    }

    @Test("keeps the Category the person created")
    func keepsCreatedCategory() throws {
        let created = try rows(
            """
            SELECT categoryId, name, icon, color, categoryType, isDefault, createdAt, updatedAt, deletedAt
            FROM categories WHERE isDefault = 0
            """)

        #expect(
            created == [
                [
                    "873130be-2370-429f-b134-ca5e62d43c2c", "Mascotas", "pets", "orange", "Spend", 0,
                    1_790_040_000_000, 1_790_040_000_000, nil,
                ]
            ])
    }

    @Test("keeps every Account of the v1 fixture")
    func keepsAccounts() throws {
        let accounts = try rows(
            """
            SELECT accountId, name, type, currency, createdAt, updatedAt, deletedAt
            FROM accounts ORDER BY createdAt
            """)

        #expect(
            accounts == [
                [
                    "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3", "Efectivo", "Cash", "PEN",
                    1_790_035_200_000, 1_790_035_200_000, nil,
                ],
                [
                    "e8d1035d-4dc3-453d-8eb7-6332f6feeb6b", "BCP", "Bank", "PEN",
                    1_790_040_000_000, 1_790_040_000_000, nil,
                ],
            ])
    }

    @Test("keeps every movement of the v1 fixture, the deleted one included")
    func keepsMovements() throws {
        let movements = try rows(
            """
            SELECT transactionId, type, amount, description, occurredAt, categoryId, accountId,
                createdAt, updatedAt, deletedAt
            FROM transactions ORDER BY createdAt
            """)

        #expect(
            movements == [
                [
                    "f46c3ef1-e46c-479c-87a7-1562dc321ef3", "Spend", 4_590, "Comida del gato", "2026-08-14T13:05:30",
                    "873130be-2370-429f-b134-ca5e62d43c2c", "e8d1035d-4dc3-453d-8eb7-6332f6feeb6b",
                    1_790_041_000_000, 1_790_041_000_000, nil,
                ],
                [
                    "2abd1054-cdea-4d2c-b7e1-4ec3e0ba82f7", "Income", 500_000, "", "2026-08-30T09:00:00",
                    "e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501", "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3",
                    1_790_042_000_000, 1_790_043_000_000, 1_790_043_000_000,
                ],
            ])
    }

    @Test("keeps the Loans of the v1 fixture, one in each direction")
    func keepsLoans() throws {
        let loans = try rows(
            """
            SELECT loanId, direction, personName, personKey, principal, interestBps, totalDue, note, lentAt,
                createdAt, updatedAt, deletedAt
            FROM loans ORDER BY createdAt
            """)

        #expect(
            loans == [
                [
                    "5268f4a2-8141-4265-a697-1292605c5357", "Lent", "Ana", "ana", 20_000, 500, 21_000, "Pasajes",
                    "2026-08-02T10:00:00", 1_790_044_000_000, 1_790_044_000_000, nil,
                ],
                [
                    "7b0f7a52-3c7e-4c55-9a0e-5d0c1f6e2b84", "Borrowed", "Luis", "luis", 8_000, 0, 8_000, "",
                    "2026-08-10T19:00:00", 1_790_044_500_000, 1_790_044_500_000, nil,
                ],
            ])
    }

    @Test("keeps the Payment of the v1 fixture")
    func keepsLoanPayments() throws {
        let payments = try rows(
            """
            SELECT paymentId, loanId, amount, method, paidAt, note, createdAt, updatedAt, deletedAt
            FROM loan_payments
            """)

        #expect(
            payments == [
                [
                    "59919325-2d70-40e5-871b-2a4b9323aecf", "5268f4a2-8141-4265-a697-1292605c5357", 5_000, "Transfer",
                    "2026-08-20T18:30:00", "", 1_790_045_000_000, 1_790_045_000_000, nil,
                ]
            ])
    }

    @Test("keeps the Monthly limits of the v1 fixture, the removed one with its empty amount")
    func keepsMonthlyLimits() throws {
        let limits = try rows(
            "SELECT month, amount, createdAt, updatedAt, deletedAt FROM monthly_limits ORDER BY month")

        #expect(
            limits == [
                ["2026-08", 150_000, 1_790_046_000_000, 1_790_046_000_000, nil],
                ["2026-09", nil, 1_790_047_000_000, 1_790_047_000_000, nil],
            ])
    }

    @Test("reads the live movement of the v1 fixture through its repository")
    func readsMovementThroughRepository() async throws {
        let repository = GRDBMovementRepository(
            database: database, clock: FixedClock(now: Date(timeIntervalSince1970: 0)))
        var iterator: any AsyncIteratorProtocol<[Movement], DomainError> = repository.movements(
            in: try Month(year: 2026, month: 8)
        ).makeAsyncIterator()

        let august = try #require(try await iterator.next(isolation: #isolation))

        #expect(
            august == [
                Movement(
                    id: MovementID("f46c3ef1-e46c-479c-87a7-1562dc321ef3"),
                    MovementInsert(
                        type: .spend,
                        amount: try Amount(cents: 4_590),
                        description: "Comida del gato",
                        occurredAt: try OccurredAt(year: 2026, month: 8, day: 14, hour: 13, minute: 5, second: 30),
                        accountID: AccountID("e8d1035d-4dc3-453d-8eb7-6332f6feeb6b"),
                        categoryID: CategoryID("873130be-2370-429f-b134-ca5e62d43c2c")
                    )
                )
            ])
    }

    @Test("reads the Accounts of the v1 fixture through their repository")
    func readsAccountsThroughRepository() async throws {
        let repository = GRDBAccountRepository(database: database)
        var iterator: any AsyncIteratorProtocol<[Account], DomainError> = repository.accounts.makeAsyncIterator()

        let accounts = try #require(try await iterator.next(isolation: #isolation))

        #expect(
            accounts == [
                Account(id: AccountID.seededCash, name: "Efectivo", type: .cash),
                Account(id: AccountID("e8d1035d-4dc3-453d-8eb7-6332f6feeb6b"), name: "BCP", type: .bank),
            ])
    }

    private func rows(_ sql: String) throws -> [StatementArguments] {
        try database.writer.read { db in
            try Row.fetchAll(db, sql: sql).map { row in StatementArguments(row.databaseValues) }
        }
    }
}
