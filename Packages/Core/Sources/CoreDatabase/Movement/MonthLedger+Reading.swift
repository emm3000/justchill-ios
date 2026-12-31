import CoreDomain
import GRDB

extension MonthLedger {
    /// Every part is read through the same `db`, so all of them are from the same moment.
    init(reading month: Month, from db: Database) throws {
        self.init(
            month: month,
            listed: try [ListedMovement](reading: month, from: db),
            movementsOfMonthBefore: try MovementRecord.live(in: month.previous)
                .fetchAll(db)
                .map { try Movement($0) },
            span: try LedgerSpan(reading: db),
            limitChanges: try MonthlyLimitRecord.live()
                .fetchAll(db)
                .map { try MonthlyLimitChange($0) }
        )
    }
}

extension [ListedMovement] {
    fileprivate init(reading month: Month, from db: Database) throws {
        let categories = try CategoryRecord.live()
            .fetchAll(db)
            .map { try Category($0) }
        // Not `live()`: a Movement keeps the name of a deleted Account.
        let accounts = try AccountRecord.fetchAll(db).map { try Account($0) }
        self = try MovementRecord.live(in: month).fetchAll(db).map { record in
            let movement = try Movement(record)
            guard let account = accounts.first(where: { $0.id == movement.accountID }) else {
                throw DomainError.storageFailure
            }
            let category = categories.first { $0.id == movement.categoryID }
            return ListedMovement(movement: movement, category: category, account: account)
        }
    }
}

extension LedgerSpan {
    fileprivate init?(reading db: Database) throws {
        let oldest = try MovementRecord.live().order(MovementRecord.occurredAt).fetchOne(db)
        let newest = try MovementRecord.live().order(MovementRecord.occurredAt.desc).fetchOne(db)
        guard let oldest, let newest else { return nil }
        self.init(first: Day(try Movement(oldest).occurredAt), last: Day(try Movement(newest).occurredAt))
    }
}
