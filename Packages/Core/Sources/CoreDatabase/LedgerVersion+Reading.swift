import CoreDomain
import GRDB

extension LedgerVersion {
    private static let tables = [
        AccountRecord.databaseTableName, CategoryRecord.databaseTableName, MovementRecord.databaseTableName,
        LoanRecord.databaseTableName, PaymentRecord.databaseTableName, MonthlyLimitRecord.databaseTableName,
    ]

    /// The sum of every `updatedAt`, deleted rows too: each write sets one, and no row is ever removed.
    /// The latest one would miss a write made with the clock moved back.
    init(reading db: Database) throws {
        let sums = try Self.tables.map { table in
            try Int64.fetchOne(db, sql: "SELECT IFNULL(SUM(updatedAt), 0) FROM \(table)") ?? 0
        }
        self.init(sums.reduce(0, +))
    }
}
