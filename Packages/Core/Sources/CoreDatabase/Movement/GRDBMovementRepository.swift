import CoreDomain
import GRDB

public final class GRDBMovementRepository: MovementRepository {
    private let database: AppDatabase
    private let clock: any WallClock

    public init(database: AppDatabase, clock: any WallClock) {
        self.database = database
        self.clock = clock
    }

    public func create(_ movement: Movement) async throws(DomainError) {
        let record: MovementRecord = MovementRecord(movement, writtenAt: clock.now.epochMilliseconds)
        do {
            try await database.writer.write { (db: Database) throws in try record.insert(db) }
        } catch {
            throw DomainError(translating: error)
        }
    }

    public func movements(in month: Month) -> any AsyncSequence<[Movement], DomainError> {
        let start: String = month.start.databaseText
        let end: String = month.next.start.databaseText
        let observation: ValueObservation<ValueReducers.Fetch<[Movement]>> = ValueObservation.tracking {
            (db: Database) throws -> [Movement] in
            try MovementRecord.live()
                .filter(MovementRecord.occurredAt >= start && MovementRecord.occurredAt < end)
                .fetchAll(db)
                .map { (record: MovementRecord) throws(DomainError) -> Movement in try Movement(record) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public func categorizedMovements(from start: OccurredAt) -> any AsyncSequence<[Movement], DomainError> {
        let startText: String = start.databaseText
        let observation: ValueObservation<ValueReducers.Fetch<[Movement]>> = ValueObservation.tracking {
            (db: Database) throws -> [Movement] in
            try MovementRecord.live()
                .filter(MovementRecord.occurredAt >= startText)
                .joining(required: MovementRecord.account.filter(AccountRecord.liveFilter))
                .joining(required: MovementRecord.category.filter(CategoryRecord.liveFilter))
                .fetchAll(db)
                .map { (record: MovementRecord) throws(DomainError) -> Movement in try Movement(record) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }
}
