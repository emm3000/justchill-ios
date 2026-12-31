import CoreUI

extension EditMovementModel.Answer {
    var text: String {
        switch self {
        case .dayNotReached: "Ese día aún no llega. Elige otro"
        case .saveFailed: "No se guardó. Prueba otra vez"
        case .deleteFailed: "No se borró. Prueba otra vez"
        case .missingAccount: "Elige una cuenta primero"
        case .noAccounts: "Crea una cuenta primero"
        }
    }

    var tone: PadLine.Tone {
        switch self {
        case .dayNotReached, .saveFailed, .deleteFailed: .failure
        case .missingAccount, .noAccounts: .attention
        }
    }
}
