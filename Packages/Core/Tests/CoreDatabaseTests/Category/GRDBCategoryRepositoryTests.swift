import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

struct GRDBCategoryRepositoryTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let repository: GRDBCategoryRepository

    init() throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        repository = GRDBCategoryRepository(database: database, clock: FixedClock(now: .distantPast))
    }

    @Test("lists the fifteen seeded Categories of both types on a fresh database")
    func listsDefaultCategories() async throws {
        var iterator = repository.categories
            .makeAsyncIterator()

        let categories = try #require(try await iterator.next(isolation: #isolation))

        #expect(categories.count == 15)
        #expect(categories.filter { $0.type == .spend }.count == 11)
        #expect(categories.filter { $0.type == .income }.count == 4)
    }

    @Test("lists Categories oldest first, each with when it was created")
    func listsOldestFirstWithCreation() async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO categories (categoryId, name, icon, color, categoryType, createdAt, updatedAt)
                    VALUES ('older', 'Mascotas', 'food', 'blue', 'Spend', 1000500, 1000500)
                    """)
        }

        var iterator = repository.categories
            .makeAsyncIterator()
        let categories = try #require(try await iterator.next(isolation: #isolation))

        #expect(categories.first?.id == CategoryID("older"))
        #expect(categories.first?.createdAt == Date(timeIntervalSince1970: 1_000.5))
        #expect(categories.map(\.createdAt) == categories.map(\.createdAt).sorted())
    }

    @Test("hides a soft-deleted Category")
    func hidesSoftDeleted() async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: "UPDATE categories SET deletedAt = 1790091000250 WHERE categoryId = ?",
                arguments: [CategoryID.seededGroceries.rawValue])
        }

        var iterator = repository.categories
            .makeAsyncIterator()
        let categories = try #require(try await iterator.next(isolation: #isolation))

        #expect(categories.count == 14)
        #expect(categories.allSatisfy { $0.id != .seededGroceries })
    }
}
