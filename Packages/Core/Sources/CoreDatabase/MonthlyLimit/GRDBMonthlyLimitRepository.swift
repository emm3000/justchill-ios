import CoreDomain
import Foundation
import GRDB

public final class GRDBMonthlyLimitRepository: MonthlyLimitRepository {
    private let database: AppDatabase
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(database: AppDatabase, clock: any WallClock, timeZone: TimeZone) {
        self.database = database
        self.clock = clock
        self.timeZone = timeZone
    }

    public func limit(for month: Month) -> any AsyncSequence<Amount?, DomainError> {
        let observation = ValueObservation.tracking { (db: Database) throws -> Amount? in
            try MonthlyLimitRecord.live()
                .fetchAll(db)
                .map { try MonthlyLimitChange($0) }
                .limit(for: month)
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public func set(_ limit: MonthlyLimit) async throws(DomainError) {
        try await writeCurrentMonth(limit.amount)
    }

    public func removeLimit() async throws(DomainError) {
        try await writeCurrentMonth(nil)
    }

    /// One transaction: the later Months, which only a clock that was ahead leaves, go only if the current one is
    /// written.
    private func writeCurrentMonth(_ amount: Amount?) async throws(DomainError) {
        let now = clock.now
        let month = Day(now, in: timeZone).month.databaseText
        let writtenAt = now.epochMilliseconds
        do {
            try await database.writer.write { db in
                try MonthlyLimitRecord.live()
                    .filter(MonthlyLimitRecord.month > month)
                    .updateAll(
                        db,
                        MonthlyLimitRecord.deletedAt.set(to: writtenAt),
                        MonthlyLimitRecord.updatedAt.set(to: writtenAt))

                // Not `live()`: a deleted row of this Month is revived, and keeps its `createdAt`.
                let stored = try MonthlyLimitRecord.fetchOne(db, key: month)
                try MonthlyLimitRecord(
                    month: month,
                    amount: try amount?.storedCents(),
                    createdAt: stored?.createdAt ?? writtenAt,
                    updatedAt: writtenAt,
                    deletedAt: nil
                ).save(db)
            }
        } catch {
            throw DomainError(translating: error)
        }
    }
}
