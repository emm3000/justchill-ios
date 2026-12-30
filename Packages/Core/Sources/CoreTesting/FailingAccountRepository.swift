import CoreDomain

public struct FailingAccountRepository: AccountRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public var accounts: any AsyncSequence<[Account], DomainError> {
        FailingSequence<[Account]>(failure: failure)
    }
}
