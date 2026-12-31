import CoreDomain

public struct FailingMovementRepository: MovementRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public func add(_ movement: Movement) async throws(DomainError) {
        throw failure
    }

    public func movements(in month: Month) -> any AsyncSequence<[Movement], DomainError> {
        FailingSequence<[Movement]>(failure: failure)
    }

    public func ledger(for month: Month) -> any AsyncSequence<MonthLedger, DomainError> {
        FailingSequence<MonthLedger>(failure: failure)
    }

    public var categoryUses: any AsyncSequence<[CategoryUse], DomainError> {
        FailingSequence<[CategoryUse]>(failure: failure)
    }

    public var lastUsedAccountID: any AsyncSequence<AccountID?, DomainError> {
        FailingSequence<AccountID?>(failure: failure)
    }
}
