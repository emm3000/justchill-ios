import CoreDomain

/// The types as the form offers them. `docs/product/accounts.md`, "The types".
extension AccountType {
    static let inOrderOfChoice: [AccountType] = [.cash, .bank, .creditCard, .wallet, .investment]

    var name: String {
        switch self {
        case .cash: "Efectivo"
        case .bank: "Banco"
        case .creditCard: "Tarjeta"
        case .wallet: "Billetera"
        case .investment: "Inversión"
        }
    }
}
