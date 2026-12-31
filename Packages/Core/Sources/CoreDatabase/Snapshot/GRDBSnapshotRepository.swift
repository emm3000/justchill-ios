import CoreDomain
import GRDB

public final class GRDBSnapshotRepository: SnapshotRepository {
    private let database: AppDatabase
    private let clock: any WallClock

    public init(database: AppDatabase, clock: any WallClock) {
        self.database = database
        self.clock = clock
    }

    public func ledger() async throws(DomainError) -> Ledger {
        do {
            return try await database.writer.read { db in try Ledger(reading: db) }
        } catch {
            throw DomainError(translating: error)
        }
    }

    public func listedMovements() async throws(DomainError) -> [ListedMovement] {
        do {
            return try await database.writer.read { db in try [ListedMovement](readingEveryMonth: db) }
        } catch {
            throw DomainError(translating: error)
        }
    }

    public func restore(_ ledger: Ledger, replacing shown: Ledger) async throws(DomainError) -> LedgerCounts {
        guard !Task.isCancelled else { throw DomainError.storageFailure }
        let now = clock.now
        // GRDB rolls back when its task is cancelled. In a task of its own, leaving the page does not stop the write.
        let writing = Task { [database] in
            try await database.writer.write { db in
                guard try Ledger(reading: db).hasSameRows(as: shown) else { throw DomainError.changedSinceShown }
                return try ledger.replaceLiveRows(in: db, at: now)
            }
        }
        do {
            return try await writing.value
        } catch {
            throw DomainError(translating: error)
        }
    }
}
