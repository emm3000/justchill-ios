import CoreDomain

extension MovementType {
    /// What the pad and "Más" ask before a Category is tapped.
    var categoryQuestion: String {
        switch self {
        case .spend: "¿En qué?"
        case .income: "¿De dónde vino?"
        }
    }
}
