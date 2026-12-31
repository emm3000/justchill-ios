public protocol MovementRepository: Sendable {
    /// Adding an id that is already stored replaces that Movement, so a repeated save makes one. If it was changed
    /// or deleted since it was saved, it writes nothing and throws `alreadyNoted`.
    func add(_ movement: Movement) async throws(DomainError)
    func ledger(for month: Month) -> any AsyncSequence<MonthLedger, DomainError>
    /// One for each stored Movement that has a Category, in no order.
    var categoryUses: any AsyncSequence<[CategoryUse], DomainError> { get }
    /// The Account of the Movement that occurred latest, on a tie the one saved last.
    var lastUsedAccountID: any AsyncSequence<AccountID?, DomainError> { get }
}
