import CoreDomain

public struct FailingCategoryRepository: CategoryRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public var categories: any AsyncSequence<[Category], DomainError> {
        FailingSequence<[Category]>(failure: failure)
    }

    public var list: any AsyncSequence<CategoryList, DomainError> {
        FailingSequence<CategoryList>(failure: failure)
    }

    public func add(_ draft: CategoryDraft) async throws(DomainError) -> Category {
        throw failure
    }

    public func edit(_ id: CategoryID, with changes: CategoryChanges) async throws(DomainError) {
        throw failure
    }

    public func delete(_ id: CategoryID) async throws(DomainError) {
        throw failure
    }
}
