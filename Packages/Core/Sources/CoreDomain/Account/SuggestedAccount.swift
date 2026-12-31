/// An Account that is added with one tap.
public struct SuggestedAccount: Hashable, Sendable {
    public let name: String
    public let type: AccountType

    static let all = [
        SuggestedAccount(name: "Efectivo", type: .cash),
        SuggestedAccount(name: "Yape", type: .wallet),
        SuggestedAccount(name: "Plin", type: .wallet),
        SuggestedAccount(name: "Tarjeta de crédito", type: .creditCard),
        SuggestedAccount(name: "BCP", type: .bank),
        SuggestedAccount(name: "Interbank", type: .bank),
        SuggestedAccount(name: "BBVA", type: .bank),
        SuggestedAccount(name: "Scotiabank", type: .bank),
    ]
}

extension [Account] {
    /// Those whose name no live Account has.
    public var missingSuggestions: [SuggestedAccount] {
        SuggestedAccount.all.filter { suggestion in
            !contains { $0.name.isSameName(as: suggestion.name) }
        }
    }
}
