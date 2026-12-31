import CoreDomain

public struct FailingAccountRepository: AccountRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public var accounts: any AsyncSequence<[Account], DomainError> {
        FailingSequence<[Account]>(failure: failure)
    }

    public var countedAccounts: any AsyncSequence<[CountedAccount], DomainError> {
        FailingSequence<[CountedAccount]>(failure: failure)
    }

    public func add(name: String, type: AccountType) async throws(DomainError) -> Account {
        throw failure
    }

    public func edit(_ id: AccountID, name: String, type: AccountType) async throws(DomainError) {
        throw failure
    }

    public func delete(_ id: AccountID) async throws(DomainError) {
        throw failure
    }
}
