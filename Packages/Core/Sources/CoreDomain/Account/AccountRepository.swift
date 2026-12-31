public protocol AccountRepository: Sendable {
    var accounts: any AsyncSequence<[Account], DomainError> { get }
    var countedAccounts: any AsyncSequence<[CountedAccount], DomainError> { get }

    func add(name: String, type: AccountType) async throws(DomainError) -> Account
    func edit(_ id: AccountID, name: String, type: AccountType) async throws(DomainError)
    func delete(_ id: AccountID) async throws(DomainError)
}
