import CoreDomain
import CoreUI

extension CoreDomain.Category {
    /// What VoiceOver says before the tap: what it saves, once there is an Amount.
    func spokenName(saving amount: Amount) -> String {
        guard amount > .zero else { return name }
        return "Guardar \(MoneyText(amount).text) en \(name)"
    }
}
