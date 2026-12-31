import CoreDomain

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
