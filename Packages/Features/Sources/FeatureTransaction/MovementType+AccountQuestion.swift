import CoreDomain

extension MovementType {
    var accountQuestion: String {
        switch self {
        case .spend: "¿Con qué pagaste?"
        case .income: "¿Dónde entró?"
        }
    }
}
