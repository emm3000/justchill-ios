import CoreDomain
import GRDB

public final class GRDBAccountRepository: AccountRepository {
    private let database: AppDatabase

    public init(database: AppDatabase) {
        self.database = database
    }

    public var accounts: any AsyncSequence<[Account], DomainError> {
        let observation = ValueObservation.tracking { db in
            try AccountRecord.live()
                .order(AccountRecord.createdAt)
                .fetchAll(db)
                .map { try Account($0) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }
}
