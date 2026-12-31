/// Each write is one transaction: it refuses whole, or it is stored whole.
public protocol CategoryRepository: Sendable {
    /// Oldest first. Follows every write by itself.
    var categories: any AsyncSequence<[Category], DomainError> { get }
    /// Follows every write by itself, the Movements' too.
    var list: any AsyncSequence<CategoryList, DomainError> { get }

    /// Answers with the Category as it was stored.
    func add(_ draft: CategoryDraft) async throws(DomainError) -> Category
    /// Writes only what `changes` holds.
    func edit(_ id: CategoryID, with changes: CategoryChanges) async throws(DomainError)
    /// Its Movements keep the link, and read as having no Category.
    func delete(_ id: CategoryID) async throws(DomainError)
}
