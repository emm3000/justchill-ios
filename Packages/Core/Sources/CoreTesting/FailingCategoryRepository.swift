import CoreDomain

public struct FailingCategoryRepository: CategoryRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public var categories: any AsyncSequence<[Category], DomainError> {
        FailingSequence<[Category]>(failure: failure)
    }
}
