import CoreDomain

public struct FailingTransactionRepository: TransactionRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public func create(_ transaction: Transaction) async throws(DomainError) {
        throw failure
    }

    public func transactions(in month: Month) -> any AsyncSequence<[Transaction], DomainError> {
        FailingSequence<[Transaction]>(failure: failure)
    }

    public func categorizedTransactions(from start: OccurredAt) -> any AsyncSequence<[Transaction], DomainError> {
        FailingSequence<[Transaction]>(failure: failure)
    }
}
