import CoreDomain
import GRDB

extension LedgerVersion {
    /// SQLite counts every row this connection wrote, in any table, and the app writes through one connection.
    init(_ db: Database) {
        self.init(writes: db.totalChangesCount)
    }
}
