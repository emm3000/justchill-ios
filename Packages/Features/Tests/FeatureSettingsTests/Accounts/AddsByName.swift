import CoreDomain
import CoreTesting

/// Accounts whose adds end one by one, when the test says so. Everything else is the usual fake.
struct AddsByName: AccountRepository {
    struct Ending {
        let gate: AsyncStream<Void>
        /// Nil when it is added.
        let failure: DomainError?
    }

    let base: InMemoryAccountRepository
    let endings: [String: Ending]

    var accounts: any AsyncSequence<[Account], DomainError> { base.accounts }
    var countedAccounts: any AsyncSequence<[CountedAccount], DomainError> { base.countedAccounts }

    func add(name: String, type: AccountType) async throws(DomainError) -> Account {
        if let ending = endings[name] {
            for await _ in ending.gate {}
            if let failure = ending.failure { throw failure }
        }
        return try await base.add(name: name, type: type)
    }

    func edit(_ id: AccountID, name: String, type: AccountType) async throws(DomainError) {
        try await base.edit(id, name: name, type: type)
    }

    func delete(_ id: AccountID) async throws(DomainError) {
        try await base.delete(id)
    }
}
