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
        try await write { db, writtenAt in
            let record = try MovementRecord(movement, createdAt: writtenAt, updatedAt: writtenAt)
            if try record.exists(db) {
                try record.replaceUntouched(in: db)
            } else {
                try record.insert(db)
            }
        }
    }

    public func save(_ change: MovementChange, to movementID: MovementID, today: Day) async throws(DomainError) {
        try await write { db, writtenAt in
            guard let record = try MovementRecord.live(movementID).fetchOne(db) else {
                throw DomainError.movementNotFound
            }
            let stored = try Movement(record)
            let change = change.differing(from: stored)
            guard !change.isEmpty else { return }
            let changed = try Movement(saving: change, over: stored, today: today)
            try MovementRecord(changed, createdAt: record.createdAt, updatedAt: writtenAt).update(db)
        }
    }

    public func delete(_ movementID: MovementID) async throws(DomainError) -> DeletedMovement {
        try await write { db, writtenAt in
            guard let record = try MovementRecord.live(movementID).fetchOne(db) else {
                throw DomainError.movementNotFound
            }
            try MovementRecord.live(movementID).setDeletedAt(writtenAt, writtenAt: writtenAt, in: db)
            return DeletedMovement(movement: try Movement(record), version: try LedgerVersion(reading: db))
        }
    }

    public func undoAdding(_ movement: Movement) async throws(DomainError) {
        try await write { db, writtenAt in
            guard let record = try MovementRecord.untouched(movement.id).fetchOne(db),
                try Movement(record) == movement, try record.hasLiveAccountAndCategory(in: db)
            else { throw DomainError.changedSinceShown }
            try MovementRecord.live(movement.id).setDeletedAt(writtenAt, writtenAt: writtenAt, in: db)
        }
    }

    public func undoDeleting(_ deleted: DeletedMovement) async throws(DomainError) {
        try await write { db, writtenAt in
            let request = MovementRecord.filter(key: deleted.movement.id.rawValue).filter(!MovementRecord.liveFilter)
            guard try deleted.version == LedgerVersion(reading: db), let record = try request.fetchOne(db),
                try Movement(record) == deleted.movement
            else { throw DomainError.changedSinceShown }
            try request.setDeletedAt(nil, writtenAt: writtenAt, in: db)
        }
    }

    public func split(
        _ shown: Movement, into people: [SplitPerson], today: Day
    ) async throws(DomainError) -> Split {
        try await write { db, writtenAt in
            guard let record = try MovementRecord.live(shown.id).fetchOne(db) else {
                throw DomainError.movementNotFound
            }
            let known = try LoanLedger(reading: LoanRecord.live(with: people.map(\.person.key)), from: db)
            let split = try Split(
                saving: people, of: shown, over: try Movement(record), knownIn: known, today: today)
            try MovementRecord(split.reducedSpend, createdAt: record.createdAt, updatedAt: writtenAt)
                .update(db, columns: [MovementRecord.amount, MovementRecord.updatedAt])
            let liveCategoryName = try record.liveCategoryName(in: db)
            for loan in split.loans(liveCategoryName: liveCategoryName) {
                try LoanRecord(loan, writtenAt: writtenAt).insert(db)
            }
            return split
        }
    }

    public func movement(_ movementID: MovementID) -> any AsyncSequence<Movement?, DomainError> {
        let observation = ValueObservation.tracking { db in
            try MovementRecord.live(movementID)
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

    public func found(by filter: MovementFilter) -> any AsyncSequence<FoundMovements, DomainError> {
        // The whole block runs away from the main actor, so a long ledger does not hold the screen.
        let observation = ValueObservation.tracking { db in
            FoundMovements(
                by: filter,
                in: try [ListedMovement](readingEveryMonth: db),
                liveCategories: try CategoryRecord.live().fetchAll(db).map { try Category($0) })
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

    /// One transaction: when `change` throws, nothing it wrote stays.
    private func write<Value: Sendable>(
        _ change: @escaping @Sendable (Database, _ writtenAt: Int64) throws -> Value
    ) async throws(DomainError) -> Value {
        let writtenAt = clock.now.epochMilliseconds
        do {
            return try await database.writer.write { db in try change(db, writtenAt) }
        } catch {
            throw DomainError(translating: error)
        }
    }
}

extension MovementRecord {
    /// The live row that a save left, if nobody has changed it since.
    fileprivate static func untouched(_ movementID: MovementID) -> QueryInterfaceRequest<MovementRecord> {
        live(movementID).filter(updatedAt == createdAt)
    }

    /// Writes over the row that an earlier save of the same pad left, if nobody has changed or deleted it since.
    fileprivate func replaceUntouched(in db: Database) throws {
        guard try !Self.untouched(MovementID(movementID)).isEmpty(db) else { throw DomainError.alreadyNoted }
        try update(db)
    }

    fileprivate func liveCategoryName(in db: Database) throws -> String? {
        guard let categoryID else { return nil }
        return try CategoryRecord.live(CategoryID(categoryID)).fetchOne(db)?.name
    }

    /// True too with no Category.
    fileprivate func hasLiveAccountAndCategory(in db: Database) throws -> Bool {
        guard try !AccountRecord.live().filter(key: accountID).isEmpty(db) else { return false }
        guard let categoryID else { return true }
        return try !CategoryRecord.live().filter(key: categoryID).isEmpty(db)
    }
}

extension QueryInterfaceRequest<MovementRecord> {
    fileprivate func setDeletedAt(_ deletedAt: Int64?, writtenAt: Int64, in db: Database) throws {
        try updateAll(
            db, MovementRecord.deletedAt.set(to: deletedAt), MovementRecord.updatedAt.set(to: writtenAt))
    }
}
