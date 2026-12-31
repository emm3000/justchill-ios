import CoreDomain
import GRDB

extension MonthReportLedger {
    /// Every part is read through the same `db`, so all of them are from the same moment.
    init(reading month: Month, from db: Database) throws {
        let start = month.lastMonths[0].start.databaseText
        let end = month.previous.start.databaseText
        self.init(
            monthLedger: try MonthLedger(reading: month, from: db),
            earlier: try MovementRecord.live()
                .filter(MovementRecord.occurredAt >= start && MovementRecord.occurredAt < end)
                .fetchAll(db)
                .map { try Movement($0) },
            limitChanges: try MonthlyLimitRecord.live()
                .fetchAll(db)
                .map { try MonthlyLimitChange($0) },
            categories: try CategoryRecord.live()
                .fetchAll(db)
                .map { try Category($0) },
            liveAccountIDs: Set(try AccountRecord.live().fetchAll(db).map { AccountID($0.accountID) })
        )
    }
}
