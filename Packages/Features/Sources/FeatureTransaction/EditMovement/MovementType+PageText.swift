import CoreDomain

/// The words of the page of a Movement that depend on its type.
extension MovementType {
    var categoryLabel: String {
        switch self {
        case .spend: "En qué"
        case .income: "De dónde vino"
        }
    }

    var accountLabel: String {
        switch self {
        case .spend: "Con qué"
        case .income: "Dónde entró"
        }
    }

    /// What the choice of the Category asks. The pad asks it before there is a Movement.
    var savedCategoryQuestion: String {
        switch self {
        case .spend: "¿En qué fue?"
        case .income: "¿De dónde vino?"
        }
    }

    var groupName: String {
        switch self {
        case .spend: "Gastos"
        case .income: "Ingresos"
        }
    }

    var spokenDelete: String {
        switch self {
        case .spend: "Borrar gasto"
        case .income: "Borrar ingreso"
        }
    }

    var lossWarning: String {
        switch self {
        case .spend: "Se pierde lo que cambiaste en este gasto."
        case .income: "Se pierde lo que cambiaste en este ingreso."
        }
    }
}
