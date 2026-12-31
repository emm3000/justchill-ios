import CoreDomain

extension MovementType {
    /// What the list of Accounts asks.
    var accountQuestion: String {
        switch self {
        case .spend: "¿Con qué pagaste?"
        case .income: "¿Dónde entró?"
        }
    }
}
