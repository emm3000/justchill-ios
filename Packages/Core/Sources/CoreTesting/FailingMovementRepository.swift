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
}
