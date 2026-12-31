import CoreDomain

/// The words of Categorías that depend on the type on screen.
extension CategoryType {
    static let inOrderOfChoice: [CategoryType] = [.spend, .income]

    var groupName: String {
        switch self {
        case .spend: "Gastos"
        case .income: "Ingresos"
        }
    }

    var emptyTitle: String {
        switch self {
        case .spend: "Sin categorías de gasto"
        case .income: "Sin categorías de ingreso"
        }
    }

    var emptyText: String {
        switch self {
        case .spend: "Crea una y sabrás en qué se va tu plata."
        case .income: "Crea una y sabrás de dónde viene tu plata."
        }
    }
}
