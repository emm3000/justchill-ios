import CoreDomain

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
