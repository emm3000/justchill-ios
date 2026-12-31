import CoreDomain
import GRDB

@testable import CoreDatabase

/// The rows of `loans` and `loan_payments`, written and read with no repository.
struct LoanTables {
    let database: AppDatabase

    /// As a copy would leave them, with `createdAt` and `updatedAt` at 1.
    func store(_ loans: [LoanWithPayments]) async throws {
        try await database.writer.write { db in
            for stored in loans {
                try LoanRecord(stored.loan, writtenAt: 1).insert(db)
                for payment in stored.payments {
                    try PaymentRecord(payment, writtenAt: 1).insert(db)
                }
            }
        }
    }

    /// Every row and column of both tables, deleted rows too, to see that nothing changed.
    func everything() async throws -> [String] {
        try await database.writer.read { db in
            let loans = try Row.fetchAll(db, sql: "SELECT * FROM loans ORDER BY loanId")
            let payments = try Row.fetchAll(db, sql: "SELECT * FROM loan_payments ORDER BY paymentId")
            return (loans + payments).map(\.description)
        }
    }

    /// The ids of the live Loans, then those of the live Payments.
    func liveIDs() async throws -> [String] {
        try await database.writer.read { db in
            try String.fetchAll(db, sql: "SELECT loanId FROM loans WHERE deletedAt IS NULL ORDER BY loanId")
                + String.fetchAll(
                    db, sql: "SELECT paymentId FROM loan_payments WHERE deletedAt IS NULL ORDER BY paymentId")
        }
    }

    /// `createdAt`, `updatedAt` and `deletedAt` of a Loan or a Payment.
    func times(of id: String) async throws -> [Int64?]? {
        try await database.writer.read { db in
            try Row.fetchOne(
                db,
                sql: """
                    SELECT createdAt, updatedAt, deletedAt FROM loans WHERE loanId = :id
                    UNION ALL
                    SELECT createdAt, updatedAt, deletedAt FROM loan_payments WHERE paymentId = :id
                    """,
                arguments: ["id": id]
            )
            .map { [$0["createdAt"], $0["updatedAt"], $0["deletedAt"]] }
        }
    }

    /// Makes every write of this kind on a row that matches fail, as a full disk would half way.
    func refuse(_ write: String, on table: String, when condition: String) async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    CREATE TRIGGER refuse BEFORE \(write) ON \(table) WHEN \(condition)
                    BEGIN SELECT RAISE(ABORT, 'refused'); END
                    """)
        }
    }

    /// One text for each row of a query with one column.
    func lines(_ sql: String) async throws -> [String] {
        try await database.writer.read { db in try String.fetchAll(db, sql: sql) }
    }

    func execute(_ sql: String) async throws {
        try await database.writer.write { db in try db.execute(sql: sql) }
    }
}
