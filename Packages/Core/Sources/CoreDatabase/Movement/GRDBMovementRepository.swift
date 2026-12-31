import CoreDomain
import GRDB

public final class GRDBMovementRepository: MovementRepository {
    private let database: AppDatabase
    private let clock: any WallClock

    public init(database: AppDatabase, clock: any WallClock) {
        self.database = database
        self.clock = clock
    }

    public func add(_ movement: Movement) async throws(DomainError) {
        let record: MovementRecord = MovementRecord(movement, writtenAt: clock.now.epochMilliseconds)
        do {
            try await database.writer.write { db in
                // Not `insert(onConflict: .ignore)`, which would also swallow a row that breaks a rule.
                guard try !record.exists(db) else { return }
                try record.insert(db)
            }
        } catch {
            throw DomainError(translating: error)
        }
    }

    public func movements(in month: Month) -> any AsyncSequence<[Movement], DomainError> {
        let observation: ValueObservation<ValueReducers.Fetch<[Movement]>> = ValueObservation.tracking {
            (db: Database) throws -> [Movement] in
            try MovementRecord.live(in: month)
                .fetchAll(db)
                .map { (record: MovementRecord) throws(DomainError) -> Movement in try Movement(record) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public func ledger(for month: Month) -> any AsyncSequence<MonthLedger, DomainError> {
        let observation: ValueObservation<ValueReducers.Fetch<MonthLedger>> = ValueObservation.tracking {
            (db: Database) throws -> MonthLedger in
            try MonthLedger(reading: month, from: db)
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public var categoryUses: any AsyncSequence<[CategoryUse], DomainError> {
        let observation: ValueObservation<ValueReducers.Fetch<[CategoryUse]>> = ValueObservation.tracking {
            (db: Database) throws -> [CategoryUse] in
            let liveCategoryIDs = CategoryRecord.live().select(CategoryRecord.categoryID)
            return try MovementRecord.live()
                .filter(liveCategoryIDs.contains(MovementRecord.categoryID))
                .fetchAll(db)
                .map { (record: MovementRecord) throws(DomainError) -> CategoryUse in try CategoryUse(record) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public var lastUsedAccountID: any AsyncSequence<AccountID?, DomainError> {
        let observation: ValueObservation<ValueReducers.Fetch<AccountID?>> = ValueObservation.tracking {
            (db: Database) throws -> AccountID? in
            let latest = try MovementRecord.live()
                .order(MovementRecord.occurredAt.desc, MovementRecord.createdAt.desc)
                .fetchOne(db)
            guard let latest else { return nil }
            let account = AccountRecord.live().filter(AccountRecord.accountID == latest.accountID)
            guard try !account.isEmpty(db) else { return nil }
            return AccountID(latest.accountID)
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }
}
