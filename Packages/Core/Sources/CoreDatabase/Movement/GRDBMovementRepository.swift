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
        let record = MovementRecord(movement, writtenAt: clock.now.epochMilliseconds)
        do {
            try await database.writer.write { db in
                guard try record.exists(db) else { return try record.insert(db) }
                let untouched = MovementRecord.live()
                    .filter(key: record.movementID)
                    .filter(MovementRecord.updatedAt == MovementRecord.createdAt)
                guard try !untouched.isEmpty(db) else { throw DomainError.alreadyNoted }
                try record.update(db)
            }
        } catch {
            throw DomainError(translating: error)
        }
    }

    public func ledger(for month: Month) -> any AsyncSequence<MonthLedger, DomainError> {
        let observation = ValueObservation.tracking { db in
            try MonthLedger(reading: month, from: db)
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public var categoryUses: any AsyncSequence<[CategoryUse], DomainError> {
        let observation = ValueObservation.tracking { db in
            let liveCategoryIDs = CategoryRecord.live().select(CategoryRecord.categoryID)
            return try MovementRecord.live()
                .filter(liveCategoryIDs.contains(MovementRecord.categoryID))
                .fetchAll(db)
                .map { try CategoryUse($0) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public var lastUsedAccountID: any AsyncSequence<AccountID?, DomainError> {
        let observation = ValueObservation.tracking { (db: Database) throws -> AccountID? in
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
