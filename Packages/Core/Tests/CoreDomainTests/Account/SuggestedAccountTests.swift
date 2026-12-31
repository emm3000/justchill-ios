import CoreDomain
import Testing

/// The Accounts added with one tap. `docs/product/accounts.md`, "Adding one".
struct SuggestedAccountTests {
    @Test("only those whose name is free are offered, in their order")
    func offersTheMissingOnes() {
        let accounts = [
            Account(id: AccountID("cash"), name: "Efectivo", type: .cash),
            Account(id: AccountID("yape"), name: "yape", type: .wallet),
            Account(id: AccountID("bank"), name: "BCP", type: .bank),
        ]

        #expect(
            accounts.missingSuggestions.map(\.name)
                == ["Plin", "Tarjeta de crédito", "Interbank", "BBVA", "Scotiabank"])
    }

    @Test("each one brings its type")
    func bringsItsType() {
        let types: [AccountType] = [.cash, .wallet, .wallet, .creditCard, .bank, .bank, .bank, .bank]

        #expect([Account]().missingSuggestions.map(\.type) == types)
    }
}
