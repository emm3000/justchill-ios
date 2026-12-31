import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// `docs/product/copy-file.md`, "What iOS writes".
struct GRDBLedgerReadTests {
    private let directory: TemporaryDirectory
    private let tables: LedgerTables
    private let repository: GRDBSnapshotRepository

    init() async throws {
        directory = try TemporaryDirectory()
        let database = try AppDatabase.open(at: directory.databaseURL)
        tables = LedgerTables(database: database)
        repository = GRDBSnapshotRepository(database: database, clock: try FixedClock("2026-12-28T18:45:00Z"))
    }

    @Test("a new install holds the seed, in its order, and is untouched")
    func newInstall() async throws {
        let ledger = try await repository.ledger()

        #expect(ledger == .seeded)
        #expect(ledger.isUntouched)
    }

    @Test("what was written and then deleted is left out", arguments: LedgerTables.ids.keys.sorted())
    func leavesDeletedRowsOut(table: String) async throws {
        try await tables.storePhoneInUse()
        let id = [
            "accounts": "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3", "categories": "cat-gato",
            "transactions": "mov-6", "loans": "loan-carla", "loan_payments": "pay-carla", "monthly_limits": "2026-12",
        ]
        let deleted = try #require(id[table])
        let column = try #require(LedgerTables.ids[table])
        try await tables.execute("UPDATE \(table) SET deletedAt = 9 WHERE \(column) = '\(deleted)'")

        let ledger = try await repository.ledger()

        #expect(!ledger.allIDs.contains(deleted))
    }

    @Test("a Movement whose Category was deleted goes Uncategorized")
    func deletedCategory() async throws {
        try await tables.storePhoneInUse()
        try await tables.execute("UPDATE categories SET deletedAt = 9 WHERE categoryId = 'cat-gato'")

        let movements = try await repository.ledger().movements

        #expect(movements.map(\.id.rawValue) == ["mov-6", "mov-1"])
        #expect(movements.map(\.categoryID) == [nil, CategoryID("cat-mascotas")])
    }

    @Test("an Account that was deleted goes while a live Movement names it")
    func deletedAccount() async throws {
        try await tables.storePhoneInUse()
        try await tables.execute("UPDATE accounts SET deletedAt = 9")

        let accounts = try await repository.ledger().accounts

        #expect(accounts.map(\.name) == ["Interbank"])
    }

    @Test("a Payment whose Loan was deleted does not go")
    func deletedLoan() async throws {
        try await tables.storePhoneInUse()
        try await tables.execute("UPDATE loans SET deletedAt = 9 WHERE loanId = 'loan-carla'")

        #expect(try await repository.ledger().payments.isEmpty)
    }

    @Test("the Movements of the table are every live one, of every Month, with their Category and their Account")
    func listsMovements() async throws {
        try await tables.storePhoneInUse()

        let listed = try await repository.listedMovements().sorted { $0.movement.id < $1.movement.id }

        #expect(listed.map(\.movement.id.rawValue) == ["mov-1", "mov-6"])
        #expect(listed.map(\.category?.name) == ["Mascotas", "Gato"])
        #expect(listed.map(\.account.name) == ["Interbank", "Interbank"])
    }

    @Test("in the table, a Movement keeps the name of a deleted Account")
    func listsDeletedAccount() async throws {
        try await tables.storePhoneInUse()
        try await tables.execute("UPDATE accounts SET deletedAt = 9")

        let listed = try await repository.listedMovements()

        #expect(listed.map(\.account.name) == ["Interbank", "Interbank"])
    }

    @Test("in the table, a Movement whose Category was deleted has none")
    func listsDeletedCategory() async throws {
        try await tables.storePhoneInUse()
        try await tables.execute("UPDATE categories SET deletedAt = 9 WHERE categoryId = 'cat-gato'")

        let listed = try await repository.listedMovements().sorted { $0.movement.id < $1.movement.id }

        #expect(listed.map(\.category?.name) == ["Mascotas", nil])
    }

    @Test("a table with a row that cannot be read is not handed over in part")
    func unreadableListedRow() async throws {
        try await tables.storePhoneInUse()
        try await tables.execute("UPDATE accounts SET type = 'Gold'")

        await #expect(throws: DomainError.storageFailure) { try await repository.listedMovements() }
    }

    @Test("Accounts and Categories created at the same instant go by id")
    func ordersTiesByID() async throws {
        try await tables.execute(
            """
            INSERT INTO accounts (accountId, name, type, createdAt, updatedAt)
            VALUES ('b', 'B', 'Bank', 5, 5), ('c', 'C', 'Bank', 4, 4), ('a', 'A', 'Bank', 5, 5);
            INSERT INTO categories (categoryId, name, icon, color, categoryType, createdAt, updatedAt)
            VALUES ('b', 'B', 'gift', 'teal', 'Spend', 5, 5), ('c', 'C', 'gift', 'teal', 'Spend', 4, 4),
                   ('a', 'A', 'gift', 'teal', 'Spend', 5, 5);
            """)

        let ledger = try await repository.ledger()

        #expect(ledger.accounts.prefix(3).map(\.id.rawValue) == ["c", "a", "b"])
        #expect(ledger.categories.prefix(3).map(\.id.rawValue) == ["c", "a", "b"])
    }

    @Test("a ledger with a row that cannot be read is not handed over in part")
    func unreadableRow() async throws {
        try await tables.execute("UPDATE accounts SET type = 'Gold'")

        await #expect(throws: DomainError.storageFailure) { try await repository.ledger() }
    }
}

extension Ledger {
    fileprivate var allIDs: [String] {
        accounts.map(\.id.rawValue) + categories.map(\.id.rawValue) + movements.map(\.id.rawValue)
            + loans.map(\.id.rawValue) + payments.map(\.id.rawValue) + monthlyLimits.map(\.month.databaseText)
    }
}
