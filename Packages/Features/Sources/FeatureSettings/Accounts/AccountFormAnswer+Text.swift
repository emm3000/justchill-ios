import CoreDomain
import CoreUI

extension AccountFormModel.Answer {
    var text: String {
        switch self {
        case .blankName: DomainError.blankName.message
        case .nameTaken: DomainError.accountNameTaken.message
        case .nameTooLong: "Caben \(Account.longestTypedName) caracteres. Lo último no entró."
        case .addFailed: "No se agregó. Prueba otra vez"
        case .saveFailed: "No se guardó. Prueba otra vez"
        case .deleteFailed: "No se borró. Prueba otra vez"
        case .accountGone: DomainError.accountGone.message
        }
    }
}
