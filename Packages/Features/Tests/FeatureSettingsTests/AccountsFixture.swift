import CoreDomain
import CoreTesting
import Testing

/// The ledger of the worked examples in `docs/product/accounts.md`.
struct AccountsFixture {
    let cash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    let yape = Account(id: AccountID("yape"), name: "Yape", type: .wallet)
    let bcp = Account(id: AccountID("bcp"), name: "BCP", type: .bank)
    let plin: SuggestedAccount
    let bbva: SuggestedAccount

    init() throws {
        let suggested = [Account]().missingSuggestions
        plin = try #require(suggested.first { $0.name == "Plin" })
        bbva = try #require(suggested.first { $0.name == "BBVA" })
    }

    func makeRepository(
        writeFailure: DomainError? = nil, readFailure: DomainError? = nil, writeGate: AsyncStream<Void>? = nil
    ) -> InMemoryAccountRepository {
        InMemoryAccountRepository(
            accounts: [cash, yape, bcp],
            movementCounts: [cash.id: 141, yape.id: 214],
            writeFailure: writeFailure,
            readFailure: readFailure,
            writeGate: writeGate
        )
    }
}
