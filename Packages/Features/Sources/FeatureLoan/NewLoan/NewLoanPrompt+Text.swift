import CoreDomain
import CoreUI

extension NewLoanModel.Prompt {
    func text(_ direction: LoanDirection) -> String {
        switch self {
        case .askAmount, .missingAmount: "¿Cuánto fue?"
        case .askPerson: "\(direction.whoQuestion) Toca y queda guardado"
        case .askPersonAgain: "Ya no está guardado. \(direction.whoQuestionAgain)"
        case .saveFailed: "No se guardó. Toca a la persona otra vez"
        }
    }

    var tone: PadLine.Tone {
        switch self {
        case .askAmount: .quiet
        case .askPerson, .askPersonAgain: .normal
        case .missingAmount: .attention
        case .saveFailed: .failure
        }
    }

    var isAnswer: Bool {
        switch self {
        // `askPersonAgain` is read once, when the pad opens.
        case .askAmount, .askPerson, .askPersonAgain: false
        case .missingAmount, .saveFailed: true
        }
    }
}

extension NewLoanModel.Refusal {
    var text: String {
        switch self {
        case .personIsUser: "Tú no puedes ser la otra persona"
        case .saveFailed: "No se guardó. Prueba otra vez"
        }
    }
}
