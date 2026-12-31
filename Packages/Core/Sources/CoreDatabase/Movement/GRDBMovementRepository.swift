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
        let writtenAt = clock.now.epochMilliseconds
        do {
            try await database.writer.write { db in
                let record = try MovementRecord(movement, createdAt: writtenAt, updatedAt: writtenAt)
                if try record.exists(db) {
                    try record.replaceUntouched(in: db)
                } else {
                    try record.insert(db)
                }
            }
        } catch {
            throw DomainError(translating: error)
        }
    }

    public func save(_ change: MovementChange, to movementID: MovementID, today: Day) async throws(DomainError) {
        let writtenAt = clock.now.epochMilliseconds
        do {
            try await database.writer.write { db in
                let request = MovementRecord.live().filter(key: movementID.rawValue)
                guard let record = try request.fetchOne(db) else { throw DomainError.movementNotFound }
                let stored = try Movement(record)
                let change = change.differing(from: stored)
                guard !change.isEmpty else { return }
                let changed = try Movement(saving: change, over: stored, today: today)
                try MovementRecord(changed, createdAt: record.createdAt, updatedAt: writtenAt).update(db)
            }
        } catch {
            throw DomainError(translating: error)
        }
    }

    public func delete(_ movementID: MovementID) async throws(DomainError) {
        let writtenAt = clock.now.epochMilliseconds
        do {
            try await database.writer.write { db in
                let deletedCount = try MovementRecord.live()
                    .filter(key: movementID.rawValue)
                    .updateAll(
                        db,
                        MovementRecord.deletedAt.set(to: writtenAt),
                        MovementRecord.updatedAt.set(to: writtenAt))
                guard deletedCount > 0 else { throw DomainError.movementNotFound }
            }
        } catch {
            throw DomainError(translating: error)
        }
    }

    public func movement(_ movementID: MovementID) -> any AsyncSequence<Movement?, DomainError> {
        let observation = ValueObservation.tracking { db in
            try MovementRecord.live()
                .filter(key: movementID.rawValue)
                .fetchOne(db)
                .map { try Movement($0) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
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

extension MovementRecord {
    /// Writes over the row that an earlier save of the same pad left, if nobody has changed or deleted it since.
    fileprivate func replaceUntouched(in db: Database) throws {
        let untouched = MovementRecord.live()
            .filter(key: movementID)
            .filter(MovementRecord.updatedAt == MovementRecord.createdAt)
        guard try !untouched.isEmpty(db) else { throw DomainError.alreadyNoted }
        try update(db)
    }
}
