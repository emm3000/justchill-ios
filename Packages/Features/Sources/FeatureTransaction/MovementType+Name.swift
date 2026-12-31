import CoreDomain

extension MovementType {
    var name: String {
        switch self {
        case .income: "Ingreso"
        case .spend: "Gasto"
        }
    }
}
