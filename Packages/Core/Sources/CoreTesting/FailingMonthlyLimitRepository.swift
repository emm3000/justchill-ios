import CoreDomain

public struct FailingMonthlyLimitRepository: MonthlyLimitRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public func limit(for month: Month) -> any AsyncSequence<Amount?, DomainError> {
        FailingSequence<Amount?>(failure: failure)
    }

    public func set(_ limit: MonthlyLimit) async throws(DomainError) {
        throw failure
    }

    public func removeLimit() async throws(DomainError) {
        throw failure
    }
}
