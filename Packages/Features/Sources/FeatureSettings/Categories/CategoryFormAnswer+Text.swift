import CoreDomain
import CoreUI

extension CategoryFormModel.Answer {
    /// Where the page says it.
    enum Place {
        case underName, overMainAction, inDeletion
    }

    var place: Place {
        switch self {
        case .nameTaken, .nameReserved: .underName
        case .saveFailed: .overMainAction
        case .deleteFailed: .inDeletion
        }
    }

    var text: String {
        switch self {
        case .nameTaken: DomainError.categoryNameTaken.message
        case .nameReserved: DomainError.reservedCategoryName.message
        case .saveFailed: "No se guardó. Prueba otra vez"
        case .deleteFailed: "No se borró. Prueba otra vez"
        }
    }
}
