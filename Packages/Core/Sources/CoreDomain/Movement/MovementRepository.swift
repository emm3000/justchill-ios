public protocol MovementRepository: Sendable {
    func add(_ movement: Movement) async throws(DomainError)
    func save(_ change: MovementChange, to movementID: MovementID, today: Day) async throws(DomainError)
    func delete(_ movementID: MovementID) async throws(DomainError) -> DeletedMovement
    func undoAdding(_ movement: Movement) async throws(DomainError)
    func undoDeleting(_ deleted: DeletedMovement) async throws(DomainError)
    func split(_ shown: Movement, into people: [SplitPerson], today: Day) async throws(DomainError) -> Split
    func movement(_ movementID: MovementID) -> any AsyncSequence<Movement?, DomainError>
    func ledger(for month: Month) -> any AsyncSequence<MonthLedger, DomainError>
    func found(by filter: MovementFilter) -> any AsyncSequence<FoundMovements, DomainError>
    var categoryUses: any AsyncSequence<[CategoryUse], DomainError> { get }
    var lastUsedAccountID: any AsyncSequence<AccountID?, DomainError> { get }
}
