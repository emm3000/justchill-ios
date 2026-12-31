import GRDB
import Testing

@testable import CoreDatabase

struct LedgerTables {
    static let ids = [
        "accounts": "accountId", "categories": "categoryId", "transactions": "transactionId", "loans": "loanId",
        "loan_payments": "paymentId", "monthly_limits": "month",
    ]

    let database: AppDatabase

    func everything() async throws -> [String] {
        try await database.writer.read { db in
            try Self.ids.sorted { $0.key < $1.key }.flatMap { table, id in
                try Row.fetchAll(db, sql: "SELECT * FROM \(table) ORDER BY \(id)").map { "\(table) \($0)" }
            }
        }
    }

    func ids(in table: String, where condition: String = "1") async throws -> Set<String> {
        let id = try #require(Self.ids[table])
        return try await database.writer.read { db in
            try String.fetchSet(db, sql: "SELECT \(id) FROM \(table) WHERE \(condition)")
        }
    }

    func row(_ columns: String, of id: String, in table: String) async throws -> StatementArguments? {
        let idColumn = try #require(Self.ids[table])
        return try await database.writer.read { db in
            try Row.fetchOne(db, sql: "SELECT \(columns) FROM \(table) WHERE \(idColumn) = ?", arguments: [id])
                .map { StatementArguments($0.databaseValues) }
        }
    }

    func execute(_ sql: String) async throws {
        try await database.writer.write { db in try db.execute(sql: sql) }
    }

    // The Restore tests need these: ids of the example file with other content, `cat-mascotas` with the other type,
    // and one deleted Movement.
    func storePhoneInUse() async throws {
        try await execute(
            """
            INSERT INTO accounts (accountId, name, type, currency, createdAt, updatedAt)
            VALUES ('acc-interbank', 'Interbank', 'Bank', 'PEN', 1, 1);
            INSERT INTO categories (categoryId, name, icon, color, categoryType, createdAt, updatedAt)
            VALUES ('cat-gato', 'Gato', 'gift', 'teal', 'Spend', 1, 1),
                   ('cat-mascotas', 'Mascotas', 'gift', 'teal', 'Income', 2, 2);
            INSERT INTO transactions
                (transactionId, type, amount, description, occurredAt, categoryId, accountId, createdAt, updatedAt, deletedAt)
            VALUES ('mov-1', 'Income', 990, 'Antes', '2026-10-01T08:00:00', 'cat-mascotas', 'acc-interbank', 1, 1, NULL),
                   ('mov-3', 'Income', 100, '', '2026-10-02T08:00:00', 'cat-mascotas', 'acc-interbank', 2, 3, 3),
                   ('mov-6', 'Spend', 500, '', '2026-12-20T08:00:00', 'cat-gato', 'acc-interbank', 4, 4, NULL);
            INSERT INTO loans
                (loanId, direction, personName, personKey, principal, interestBps, totalDue, note, lentAt, createdAt, updatedAt)
            VALUES ('loan-rosa', 'Borrowed', 'Rosita', 'rosita', 1, 5, 2, 'Antes', '2026-01-01T08:00:00', 1, 1),
                   ('loan-carla', 'Lent', 'Carla', 'carla', 5000, 0, 5000, '', '2026-12-20T08:00:00', 2, 2);
            INSERT INTO loan_payments (paymentId, loanId, amount, method, paidAt, note, createdAt, updatedAt)
            VALUES ('pay-1', 'loan-carla', 1, 'Transfer', '2026-12-21T08:00:00', 'Antes', 1, 1),
                   ('pay-carla', 'loan-carla', 100, 'Cash', '2026-12-22T08:00:00', '', 2, 2);
            INSERT INTO monthly_limits (month, amount, createdAt, updatedAt)
            VALUES ('2026-11', 100000, 1, 1), ('2026-12', 180000, 2, 2);
            """)
    }
}
