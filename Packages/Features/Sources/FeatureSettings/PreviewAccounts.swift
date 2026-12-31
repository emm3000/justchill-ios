#if DEBUG
import CoreDomain
import CoreTesting

enum PreviewAccounts {
    static let cash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    static let yape = Account(id: AccountID("yape"), name: "Yape", type: .wallet)
    static let bcp = Account(id: AccountID("bcp"), name: "BCP", type: .bank)
    static let longName = Account(
        id: AccountID("long"), name: "Tarjeta de crédito compartida con mi hermana", type: .creditCard)

    static func repository(
        writeFailure: DomainError? = nil, writeGate: AsyncStream<Void>? = nil
    ) -> InMemoryAccountRepository {
        InMemoryAccountRepository(
            accounts: [cash, yape, bcp],
            movementCounts: [cash.id: 141, yape.id: 214],
            writeFailure: writeFailure,
            writeGate: writeGate
        )
    }
}
#endif
