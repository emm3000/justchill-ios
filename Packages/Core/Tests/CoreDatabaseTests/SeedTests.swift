import Foundation
import GRDB
import Testing

@testable import CoreDatabase

struct SeedTests {
    private static let seededAt: Int64 = 1_790_035_200_000

    private let directory: TemporaryDirectory
    private let database: AppDatabase

    init() throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
    }

    @Test("seeds the fifteen Categories of the amount pad, in its order")
    func seedsCategories() throws {
        let seeded = try database.writer.read { db in try SeededCategory.stored(in: db) }

        #expect(seeded == SeededCategory.inCreationOrder)
    }

    @Test("seeds no other Category")
    func seedsNothingElse() throws {
        let count = try database.writer.read { db in
            try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM categories")
        }

        #expect(count == 15)
    }

    @Test("creates the seeded Categories one millisecond apart, from the fixed time")
    func spacesCategories() throws {
        let stamps = try database.writer.read { db in
            try Row.fetchAll(db, sql: "SELECT createdAt, updatedAt FROM categories ORDER BY createdAt")
                .map { row in StatementArguments(row.databaseValues) }
        }

        #expect(stamps == (0..<15).map { [Self.seededAt + $0, Self.seededAt + $0] })
    }

    @Test("seeds one Account, Efectivo, at the fixed time")
    func seedsCashAccount() throws {
        let accounts = try database.writer.read { db in
            try Row.fetchAll(
                db, sql: "SELECT accountId, name, type, currency, createdAt, updatedAt, deletedAt FROM accounts"
            )
            .map { row in StatementArguments(row.databaseValues) }
        }

        #expect(
            accounts == [
                [
                    "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3", "Efectivo", "Cash", "PEN", Self.seededAt, Self.seededAt,
                    nil,
                ]
            ])
    }
}
