import CoreDomain
import CoreUI

/// In place of "Borrar BCP": why that Account cannot be deleted.
struct DeletionRefusalText: Equatable {
    let text: String

    init(_ refusal: DomainError, of accountName: String) {
        guard case .accountInUse(let movements) = refusal else {
            text = refusal.message
            return
        }
        let count = MovementCountText(movements).text
        let say = movements == 1 ? "dice" : "dicen"
        text = "No se puede borrar: \(count) \(say) que pagaste con \(accountName)."
    }
}
