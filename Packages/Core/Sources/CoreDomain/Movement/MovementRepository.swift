public protocol MovementRepository: Sendable {
    /// Adding an id that is already stored replaces that Movement, so a repeated save makes one. If it was changed
    /// or deleted since it was saved, it writes nothing and throws `alreadyNoted`.
    func add(_ movement: Movement) async throws(DomainError)
    /// Writes only the values of `change` over what is stored at that moment, and nothing when it has them all.
    /// Throws `movementNotFound` when the Movement was deleted.
    func save(_ change: MovementChange, to movementID: MovementID, today: Day) async throws(DomainError)
    /// Throws `movementNotFound` when the Movement was already deleted.
    func delete(_ movementID: MovementID) async throws(DomainError) -> DeletedMovement
    /// Deletes a Movement just saved. Refuses with `changedSinceShown` when it was changed or deleted since, or its
    /// Account or its Category was deleted.
    func undoAdding(_ movement: Movement) async throws(DomainError)
    /// Refuses with `changedSinceShown` after any other write to the ledger.
    func undoDeleting(_ deleted: DeletedMovement) async throws(DomainError)
    /// Writes the user's Share in the Spend and one Loan for each of `people`, all of it or nothing.
    /// Throws `movementNotFound` when the Spend was deleted, and `changedSinceShown` when the stored one is not
    /// `shown`, so the same Split sent twice is written once.
    func split(_ shown: Movement, into people: [SplitPerson], today: Day) async throws(DomainError) -> Split
    /// Nil while it is not stored or is deleted. Its Account and its Category can be deleted ones.
    func movement(_ movementID: MovementID) -> any AsyncSequence<Movement?, DomainError>
    func ledger(for month: Month) -> any AsyncSequence<MonthLedger, DomainError>
    /// What `filter` finds in every Month. Follows every write by itself, the Categories' and the Accounts' too.
    func found(by filter: MovementFilter) -> any AsyncSequence<FoundMovements, DomainError>
    /// One for each stored Movement that has a Category, in no order.
    var categoryUses: any AsyncSequence<[CategoryUse], DomainError> { get }
    /// The Account of the Movement that occurred latest, on a tie the one saved last.
    var lastUsedAccountID: any AsyncSequence<AccountID?, DomainError> { get }
}
