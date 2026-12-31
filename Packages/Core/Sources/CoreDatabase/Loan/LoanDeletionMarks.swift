import CoreDomain
import Foundation
import GRDB

extension LoanID {
    func markDeleted(at now: Date, in db: Database) throws {
        try LoanRecord.live(self).setDeletedAt(now.epochMilliseconds, writtenAt: now, in: db)
    }

    func bringBack(at now: Date, in db: Database) throws {
        try LoanRecord.filter(LoanRecord.loanID == rawValue).setDeletedAt(nil, writtenAt: now, in: db)
    }
}

extension [PaymentID] {
    func markDeleted(at now: Date, in db: Database) throws {
        try PaymentRecord.live().filter(rawValues.contains(PaymentRecord.paymentID))
            .setDeletedAt(now.epochMilliseconds, writtenAt: now, in: db)
    }

    func bringBack(at now: Date, in db: Database) throws {
        try PaymentRecord.filter(rawValues.contains(PaymentRecord.paymentID))
            .setDeletedAt(nil, writtenAt: now, in: db)
    }

    private var rawValues: [String] {
        map(\.rawValue)
    }
}

extension QueryInterfaceRequest {
    fileprivate func setDeletedAt(_ deletedAt: Int64?, writtenAt now: Date, in db: Database) throws {
        try updateAll(
            db, Column("deletedAt").set(to: deletedAt), Column("updatedAt").set(to: now.epochMilliseconds))
    }
}
