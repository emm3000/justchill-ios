import CoreDomain
import CoreTesting
import Testing

struct AddSuggestionTests {
    private let plin: SuggestedAccount

    init() throws {
        plin = try #require([Account]().missingSuggestions.first { $0.name == "Plin" })
    }

    @Test("it answers with the Account as it was stored")
    func addsIt() async throws {
        let accounts = InMemoryAccountRepository(accounts: [])

        let outcome = await accounts.add(plin)

        let stored = try #require(accounts.stored.first)
        #expect(outcome == .added(stored))
        #expect(stored.name == "Plin")
        #expect(stored.type == .wallet)
    }

    @Test("with its name taken meanwhile it is already there, which is no failure")
    func findsItThere() async {
        let taken = Account(id: AccountID("plin"), name: "plin", type: .bank)

        #expect(await InMemoryAccountRepository(accounts: [taken]).add(plin) == .alreadyThere)
    }

    @Test("a write that fails is a failure")
    func fails() async {
        #expect(await InMemoryAccountRepository(accounts: [], writeFailure: .storageFailure).add(plin) == .failed)
    }
}
