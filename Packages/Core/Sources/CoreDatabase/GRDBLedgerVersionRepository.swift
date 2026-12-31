import CoreDomain
import GRDB

public final class GRDBLedgerVersionRepository: LedgerVersionRepository {
    private let database: AppDatabase

    public init(database: AppDatabase) {
        self.database = database
    }

    public var versions: any AsyncSequence<LedgerVersion, DomainError> {
        let observation = ValueObservation.tracking { db in
            try LedgerVersion(reading: db)
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }
}
