import Foundation
import GRDB
import Testing

@testable import CoreDatabase

struct SchemaTests {
    private struct ForeignKeyColumn: Hashable {
        let from: String
        let parent: String
        let to: String
        let onDelete: String
    }

    private static let columns = [
        "accounts": [
            "accountId TEXT NOT NULL PRIMARY KEY",
            "name TEXT NOT NULL",
            "type TEXT NOT NULL DEFAULT 'Bank'",
            "currency TEXT NOT NULL DEFAULT 'PEN'",
            "updatedAt INTEGER NOT NULL",
            "createdAt INTEGER NOT NULL",
            "deletedAt INTEGER",
        ],
        "categories": [
            "categoryId TEXT NOT NULL PRIMARY KEY",
            "name TEXT NOT NULL",
            "icon TEXT NOT NULL",
            "color TEXT NOT NULL",
            "categoryType TEXT NOT NULL",
            "isDefault INTEGER NOT NULL DEFAULT 0",
            "updatedAt INTEGER NOT NULL",
            "createdAt INTEGER NOT NULL",
            "deletedAt INTEGER",
        ],
        "transactions": [
            "transactionId TEXT NOT NULL PRIMARY KEY",
            "type TEXT NOT NULL",
            "amount INTEGER NOT NULL",
            "description TEXT NOT NULL DEFAULT ''",
            "occurredAt TEXT NOT NULL",
            "categoryId TEXT",
            "accountId TEXT NOT NULL",
            "createdAt INTEGER NOT NULL",
            "updatedAt INTEGER NOT NULL",
            "deletedAt INTEGER",
        ],
        "loans": [
            "loanId TEXT NOT NULL PRIMARY KEY",
            "direction TEXT NOT NULL",
            "personName TEXT NOT NULL",
            "personKey TEXT NOT NULL",
            "principal INTEGER NOT NULL",
            "interestBps INTEGER NOT NULL DEFAULT 0",
            "totalDue INTEGER NOT NULL",
            "note TEXT NOT NULL DEFAULT ''",
            "lentAt TEXT NOT NULL",
            "createdAt INTEGER NOT NULL",
            "updatedAt INTEGER NOT NULL",
            "deletedAt INTEGER",
        ],
        "loan_payments": [
            "paymentId TEXT NOT NULL PRIMARY KEY",
            "loanId TEXT NOT NULL",
            "amount INTEGER NOT NULL",
            "method TEXT NOT NULL",
            "paidAt TEXT NOT NULL",
            "note TEXT NOT NULL DEFAULT ''",
            "createdAt INTEGER NOT NULL",
            "updatedAt INTEGER NOT NULL",
            "deletedAt INTEGER",
        ],
        "monthly_limits": [
            "month TEXT NOT NULL PRIMARY KEY",
            "amount INTEGER",
            "createdAt INTEGER NOT NULL",
            "updatedAt INTEGER NOT NULL",
            "deletedAt INTEGER",
        ],
    ]

    private let directory: TemporaryDirectory
    private let database: AppDatabase

    init() throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
    }

    @Test("migrates a new file through exactly one migration, v1")
    func appliesOneMigration() throws {
        let applied = try database.writer.read { db in try DatabaseMigrator.app.appliedIdentifiers(db) }

        #expect(DatabaseMigrator.app.migrations == ["v1-create-ledger-with-defaults"])
        #expect(applied == ["v1-create-ledger-with-defaults"])
    }

    @Test("creates the six tables of the ledger and no other")
    func createsSixTables() throws {
        let tables = try database.writer.read { db in
            try String.fetchSet(
                db,
                sql: """
                    SELECT name FROM sqlite_master
                    WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name <> 'grdb_migrations'
                    """)
        }

        #expect(tables == Set(Self.columns.keys))
    }

    @Test("gives each table exactly its columns", arguments: columns.keys.sorted())
    func createsExactColumns(table: String) throws {
        let stored = try database.writer.read { db in
            let primaryKey = try db.primaryKey(table).columns
            return try db.columns(in: table).map { column in
                var definition = "\(column.name) \(column.type)"
                if column.isNotNull { definition += " NOT NULL" }
                if primaryKey.contains(column.name) { definition += " PRIMARY KEY" }
                if let defaultValue = column.defaultValueSQL { definition += " DEFAULT \(defaultValue)" }
                return definition
            }
        }

        #expect(stored == Self.columns[table])
    }

    @Test("keys a movement's Category by id and type, with no ON DELETE, and its Account by id")
    func keysMovements() throws {
        #expect(
            try foreignKeys(of: "transactions") == [
                ForeignKeyColumn(from: "categoryId", parent: "categories", to: "categoryId", onDelete: "NO ACTION"),
                ForeignKeyColumn(from: "type", parent: "categories", to: "categoryType", onDelete: "NO ACTION"),
                ForeignKeyColumn(from: "accountId", parent: "accounts", to: "accountId", onDelete: "RESTRICT"),
            ])
    }

    @Test("keys a Payment to its Loan")
    func keysLoanPayments() throws {
        #expect(
            try foreignKeys(of: "loan_payments") == [
                ForeignKeyColumn(from: "loanId", parent: "loans", to: "loanId", onDelete: "RESTRICT")
            ])
    }

    @Test("indexes categories(categoryId, categoryType) as UNIQUE, the parent the composite key needs")
    func indexesCategoryTypeAsUnique() throws {
        let uniqueIndexColumns = try database.writer.read { db in
            try db.indexes(on: "categories").filter(\.isUnique).map(\.columns)
        }

        #expect(uniqueIndexColumns.contains(["categoryId", "categoryType"]))
    }

    private func foreignKeys(of table: String) throws -> Set<ForeignKeyColumn> {
        try database.writer.read { db in
            let rows = try Row.fetchAll(db, sql: "SELECT * FROM pragma_foreign_key_list(?)", arguments: [table])
            return Set(
                rows.map { row in
                    ForeignKeyColumn(from: row["from"], parent: row["table"], to: row["to"], onDelete: row["on_delete"])
                })
        }
    }
}
