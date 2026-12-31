import CoreUI

extension NewPaymentModel.Answer {
    var text: String {
        switch self {
        case .saveFailed: "No se guardó. Prueba otra vez"
        case .loansChanged: "Las deudas cambiaron. Mira a dónde va"
        case .notSavedAnymore: "Ya no está guardado"
        }
    }

    var tone: PadLine.Tone {
        switch self {
        case .saveFailed: .failure
        case .loansChanged: .attention
        case .notSavedAnymore: .normal
        }
    }
}
