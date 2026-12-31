import CoreDomain
import GRDB

public final class GRDBMonthReportRepository: MonthReportRepository {
    private let database: AppDatabase

    public init(database: AppDatabase) {
        self.database = database
    }

    public func ledger(for month: Month) -> any AsyncSequence<MonthReportLedger, DomainError> {
        let observation = ValueObservation.tracking { db in
            try MonthReportLedger(reading: month, from: db)
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }
}
