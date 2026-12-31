import CoreDomain
import GRDB

public final class GRDBCategoryRepository: CategoryRepository {
    private let database: AppDatabase

    public init(database: AppDatabase) {
        self.database = database
    }

    public var categories: any AsyncSequence<[Category], DomainError> {
        let observation = ValueObservation.tracking { db in
            try CategoryRecord.live()
                .order(CategoryRecord.createdAt)
                .fetchAll(db)
                .map { try Category($0) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }
}
