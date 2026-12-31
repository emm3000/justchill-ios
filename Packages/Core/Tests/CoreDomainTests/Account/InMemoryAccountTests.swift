import CoreDomain
import CoreTesting
import Testing

/// The fake the models are tested with refuses as the database does.
struct InMemoryAccountTests {
    @Test("an add under a taken name is refused and stores nothing")
    func refusesATakenName() async {
        let cash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
        let repository = InMemoryAccountRepository(accounts: [cash])

        await #expect(throws: DomainError.accountNameTaken) {
            try await repository.add(name: "efectivo", type: .cash)
        }
        #expect(repository.stored == [cash])
    }
}
