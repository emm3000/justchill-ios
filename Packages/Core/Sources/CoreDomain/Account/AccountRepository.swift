/// Each write is one transaction: it refuses whole, or it is stored whole.
public protocol AccountRepository: Sendable {
    /// Oldest first. Follows every write by itself.
    var accounts: any AsyncSequence<[Account], DomainError> { get }
    /// Oldest first. Follows every write by itself, the Movements' too.
    var countedAccounts: any AsyncSequence<[CountedAccount], DomainError> { get }

    /// Answers with the Account as it was stored.
    func add(name: String, type: AccountType) async throws(DomainError) -> Account
    func edit(_ id: AccountID, name: String, type: AccountType) async throws(DomainError)
    /// An Account that is already deleted writes nothing.
    func delete(_ id: AccountID) async throws(DomainError)
}
