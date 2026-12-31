import CoreDomain

public struct FailingMovementRepository: MovementRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public func add(_ movement: Movement) async throws(DomainError) {
        throw failure
    }

    public func save(_ change: MovementChange, to movementID: MovementID, today: Day) async throws(DomainError) {
        throw failure
    }

    public func delete(_ movementID: MovementID) async throws(DomainError) -> DeletedMovement {
        throw failure
    }

    public func undoAdding(_ movement: Movement) async throws(DomainError) {
        throw failure
    }

    public func undoDeleting(_ deleted: DeletedMovement) async throws(DomainError) {
        throw failure
    }

    public func split(
        _ shown: Movement, into people: [SplitPerson], today: Day
    ) async throws(DomainError) -> Split {
        throw failure
    }

    public func movement(_ movementID: MovementID) -> any AsyncSequence<Movement?, DomainError> {
        FailingSequence<Movement?>(failure: failure)
    }

    public func ledger(for month: Month) -> any AsyncSequence<MonthLedger, DomainError> {
        FailingSequence<MonthLedger>(failure: failure)
    }

    public func found(by filter: MovementFilter) -> any AsyncSequence<FoundMovements, DomainError> {
        FailingSequence<FoundMovements>(failure: failure)
    }

    public var categoryUses: any AsyncSequence<[CategoryUse], DomainError> {
        FailingSequence<[CategoryUse]>(failure: failure)
    }

    public var lastUsedAccountID: any AsyncSequence<AccountID?, DomainError> {
        FailingSequence<AccountID?>(failure: failure)
    }
}
