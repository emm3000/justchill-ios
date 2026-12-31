public protocol CategoryRepository: Sendable {
    var categories: any AsyncSequence<[Category], DomainError> { get }
    var list: any AsyncSequence<CategoryList, DomainError> { get }

    func add(_ draft: CategoryDraft) async throws(DomainError) -> Category
    func edit(_ id: CategoryID, with changes: CategoryChanges) async throws(DomainError)
    func delete(_ id: CategoryID) async throws(DomainError)
}
