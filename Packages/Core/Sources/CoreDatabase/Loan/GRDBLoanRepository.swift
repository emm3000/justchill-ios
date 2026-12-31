import CoreDomain
import Foundation
import GRDB

public final class GRDBLoanRepository: LoanRepository {
    private let database: AppDatabase
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(database: AppDatabase, clock: any WallClock, timeZone: TimeZone) {
        self.database = database
        self.clock = clock
        self.timeZone = timeZone
    }

    public var ledger: any AsyncSequence<LoanLedger, DomainError> {
        let observation = ValueObservation.tracking { db in
            try LoanLedger(reading: LoanRecord.live(), from: db)
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public func add(_ draft: LoanDraft) async throws(DomainError) -> Loan {
        try await write { [timeZone] db, now in
            if let stored = try LoanRecord.live(draft.id).fetchOne(db) { return try Loan(stored) }
            // Not `live()`: a deleted row keeps its id, and nothing would be saved under it.
            guard try !LoanRecord.exists(db, key: draft.id.rawValue) else { throw DomainError.changedSinceShown }
            let ledger = try LoanLedger(reading: LoanRecord.live(with: [draft.person.key]), from: db)
            let loan = try ledger.loan(recording: draft, now: now, in: timeZone)
            try LoanRecord(loan, writtenAt: now.epochMilliseconds).insert(db)
            return loan
        }
    }

    public func edit(_ shown: Loan, with changes: LoanChanges) async throws(DomainError) {
        try await write { [timeZone] db, now in
            let people = [shown.person.key, changes.person?.key].compactMap(\.self)
            let ledger = try LoanLedger(reading: LoanRecord.live(with: people), from: db)
            let changed = try ledger.loan(applying: changes, to: shown, now: now, in: timeZone)
            try LoanRecord(changed, writtenAt: now.epochMilliseconds).update(db, columns: LoanRecord.editedColumns)
        }
    }

    public func delete(_ id: LoanID) async throws(DomainError) -> DeletedLoan {
        try await write { db, now in
            guard let stored = try LoanLedger(reading: LoanRecord.live(id), from: db).loan(id) else {
                throw DomainError.changedSinceShown
            }
            try stored.payments.map(\.id).markDeleted(at: now, in: db)
            try id.markDeleted(at: now, in: db)
            return DeletedLoan(loan: stored, version: try LedgerVersion(reading: db))
        }
    }

    public func add(_ draft: PaymentDraft, to shown: PersonLoans) async throws(DomainError) -> [Payment] {
        try await write { [timeZone] db, now in
            let ledger = try LoanLedger(reading: LoanRecord.live(with: [shown.person.key]), from: db)
            let payments = try ledger.payments(recording: draft, to: shown, now: now, in: timeZone)
            for payment in payments {
                try PaymentRecord(payment, writtenAt: now.epochMilliseconds).insert(db)
            }
            return payments
        }
    }

    public func edit(_ shown: Payment, with changes: PaymentChanges) async throws(DomainError) {
        try await write { [timeZone] db, now in
            let ledger = try LoanLedger(reading: LoanRecord.live(shown.loanID), from: db)
            let changed = try ledger.payment(applying: changes, to: shown, now: now, in: timeZone)
            try PaymentRecord(changed, writtenAt: now.epochMilliseconds)
                .update(db, columns: PaymentRecord.editedColumns)
        }
    }

    public func delete(_ id: PaymentID) async throws(DomainError) -> DeletedPayment {
        try await write { db, now in
            guard
                let record = try PaymentRecord.live().filter(PaymentRecord.paymentID == id.rawValue).fetchOne(db),
                let loan = try LoanRecord.live(LoanID(record.loanID)).fetchOne(db)
            else { throw DomainError.changedSinceShown }
            try [id].markDeleted(at: now, in: db)
            return DeletedPayment(
                payment: try Payment(record), loan: try Loan(loan), version: try LedgerVersion(reading: db))
        }
    }

    public func undoAdding(_ loan: Loan) async throws(DomainError) {
        try await write { db, now in
            try LoanLedger(reading: LoanRecord.live(loan.id), from: db).checkCanUndoAdding(loan)
            try loan.id.markDeleted(at: now, in: db)
        }
    }

    public func undoAdding(_ payments: [Payment]) async throws(DomainError) {
        try await write { db, now in
            let loanIDs = payments.map(\.loanID.rawValue)
            let loans = LoanRecord.live().filter(loanIDs.contains(LoanRecord.loanID))
            try LoanLedger(reading: loans, from: db).checkCanUndoAdding(payments)
            try payments.map(\.id).markDeleted(at: now, in: db)
        }
    }

    public func undoDeleting(_ deleted: DeletedLoan) async throws(DomainError) {
        try await write { db, now in
            guard try deleted.version == LedgerVersion(reading: db) else { throw DomainError.changedSinceShown }
            try deleted.loan.loan.id.bringBack(at: now, in: db)
            try deleted.loan.payments.map(\.id).bringBack(at: now, in: db)
        }
    }

    public func undoDeleting(_ deleted: DeletedPayment) async throws(DomainError) {
        try await write { db, now in
            guard try deleted.version == LedgerVersion(reading: db) else { throw DomainError.changedSinceShown }
            try [deleted.payment.id].bringBack(at: now, in: db)
        }
    }

    /// One transaction: when `change` throws, nothing it wrote stays.
    private func write<Value: Sendable>(
        _ change: @escaping @Sendable (Database, Date) throws -> Value
    ) async throws(DomainError) -> Value {
        let now = clock.now
        do {
            return try await database.writer.write { db in try change(db, now) }
        } catch {
            throw DomainError(translating: error)
        }
    }
}
