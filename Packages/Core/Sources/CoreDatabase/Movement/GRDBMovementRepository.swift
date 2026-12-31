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
}
