import CoreDomain
import Foundation
import GRDB

extension Ledger {
    /// Leaves these rows as the only live ones, and answers with how many landed. No row is ever removed.
    /// The steps and their order are those of `docs/product/copies.md`, "What a Restore writes".
    func replaceLiveRows(in db: Database, at now: Date) throws -> LedgerCounts {
        let writtenAt = now.epochMilliseconds
        try Ledger.markEveryRowDeleted(at: writtenAt, in: db)
        try uncategorizeMovementsOfOtherType(at: writtenAt, in: db)
        try write(at: writtenAt, in: db)
        let landed = try LedgerCounts(reading: db)
        // Two ids that SQLite takes for one would share a row, and one of the two would be lost.
        guard landed == counts else { throw DomainError.storageFailure }
        return landed
    }

    private static func markEveryRowDeleted(at writtenAt: Int64, in db: Database) throws {
        try AccountRecord.markLiveDeleted(at: writtenAt, in: db)
        try CategoryRecord.markLiveDeleted(at: writtenAt, in: db)
        try MovementRecord.markLiveDeleted(at: writtenAt, in: db)
        try LoanRecord.markLiveDeleted(at: writtenAt, in: db)
        try PaymentRecord.markLiveDeleted(at: writtenAt, in: db)
        try MonthlyLimitRecord.markLiveDeleted(at: writtenAt, in: db)
    }

    /// A Category can be stored with the other type. The database refuses to change it while a Movement, deleted or
    /// not, names it with the old one (ADR 008).
    private func uncategorizeMovementsOfOtherType(at writtenAt: Int64, in db: Database) throws {
        for category in categories {
            try MovementRecord
                .filter(MovementRecord.categoryID == category.id.rawValue)
                .filter(Column(MovementRecord.CodingKeys.type) != category.type.rawValue)
                .updateAll(
                    db, MovementRecord.categoryID.set(to: nil), MovementRecord.updatedAt.set(to: writtenAt))
        }
    }

    /// Each row finds what it names already written.
    private func write(at writtenAt: Int64, in db: Database) throws {
        // One millisecond apart: both lists are read in the order they were created.
        for (createdAt, account) in zip(writtenAt..., accounts) {
            try AccountRecord(account, writtenAt: createdAt).land(at: writtenAt, in: db)
        }
        for (createdAt, category) in zip(writtenAt..., categories) {
            try CategoryRecord(Category(category, createdAt: createdAt), writtenAt: createdAt)
                .land(at: writtenAt, in: db)
        }
        // All at the same instant: that is how the pad knows them. `amount-pad.md`, "Order of Categories".
        for movement in movements {
            try MovementRecord(movement, createdAt: writtenAt, updatedAt: writtenAt).land(at: writtenAt, in: db)
        }
        for loan in loans {
            try LoanRecord(loan, writtenAt: writtenAt).land(at: writtenAt, in: db)
        }
        for payment in payments {
            try PaymentRecord(payment, writtenAt: writtenAt).land(at: writtenAt, in: db)
        }
        for limit in monthlyLimits {
            try MonthlyLimitRecord(
                month: limit.month.databaseText, amount: try limit.amount?.storedCents(), createdAt: writtenAt,
                updatedAt: writtenAt, deletedAt: nil
            ).land(at: writtenAt, in: db)
        }
    }
}

extension LedgerCounts {
    fileprivate init(reading db: Database) throws {
        self.init(
            accounts: try AccountRecord.live().fetchCount(db),
            categories: try CategoryRecord.live().fetchCount(db),
            movements: try MovementRecord.live().fetchCount(db),
            loans: try LoanRecord.live().fetchCount(db),
            payments: try PaymentRecord.live().fetchCount(db),
            monthlyLimits: try MonthlyLimitRecord.live().fetchCount(db)
        )
    }
}

extension CoreDomain.Category {
    fileprivate init(_ category: LedgerCategory, createdAt epochMilliseconds: Int64) {
        self.init(
            id: category.id, name: category.name, iconID: category.iconID, colorID: category.colorID,
            type: category.type, createdAt: Date(epochMilliseconds: epochMilliseconds))
    }
}

extension TableRecord {
    fileprivate static func markLiveDeleted(at writtenAt: Int64, in db: Database) throws {
        try live().updateAll(
            db, Column("deletedAt").set(to: writtenAt), Column("updatedAt").set(to: writtenAt))
    }
}

extension PersistableRecord where Self: FetchableRecord {
    /// Adds the row, or takes the place of the one with its id, live or deleted, which keeps its `createdAt`.
    fileprivate func land(at writtenAt: Int64, in db: Database) throws {
        _ = try upsertAndFetch(db) { _ in
            [
                Column("createdAt").noOverwrite,
                Column("updatedAt").set(to: writtenAt),
                Column("deletedAt").set(to: nil),
            ]
        }
    }
}
