import CoreDomain
import Foundation
import GRDB

extension LoanID {
    func markDeleted(at now: Date, in db: Database) throws {
        try LoanRecord.live(self).setDeletedAt(now.epochMilliseconds, writtenAt: now, in: db)
    }

    func bringBack(at now: Date, in db: Database) throws {
        let count = try LoanRecord.filter(LoanRecord.loanID == rawValue && !LoanRecord.liveFilter)
            .setDeletedAt(nil, writtenAt: now, in: db)
        guard count == 1 else { throw DomainError.changedSinceShown }
    }
}

extension [PaymentID] {
    func markDeleted(at now: Date, in db: Database) throws {
        try PaymentRecord.live().filter(rawValues.contains(PaymentRecord.paymentID))
            .setDeletedAt(now.epochMilliseconds, writtenAt: now, in: db)
    }

    /// All of them, or a refusal when one is no longer deleted.
    func bringBack(at now: Date, in db: Database) throws {
        let broughtBack =
            try PaymentRecord
            .filter(rawValues.contains(PaymentRecord.paymentID) && !PaymentRecord.liveFilter)
            .setDeletedAt(nil, writtenAt: now, in: db)
        guard broughtBack == count else { throw DomainError.changedSinceShown }
    }

    private var rawValues: [String] {
        map(\.rawValue)
    }
}

extension QueryInterfaceRequest {
    /// Answers with how many rows it wrote.
    @discardableResult
    fileprivate func setDeletedAt(_ deletedAt: Int64?, writtenAt now: Date, in db: Database) throws -> Int {
        try updateAll(
            db, Column("deletedAt").set(to: deletedAt), Column("updatedAt").set(to: now.epochMilliseconds))
    }
}
