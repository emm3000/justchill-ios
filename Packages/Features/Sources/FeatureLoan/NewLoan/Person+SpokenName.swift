import CoreDomain
import CoreUI

extension Person {
    /// What VoiceOver says before the tap: what it saves, once there is an Amount.
    func spokenName(saving amount: Amount, _ direction: LoanDirection) -> String {
        guard amount > .zero else { return name }
        return "Guardar \(MoneyText(amount).text) \(direction.loanGiven(with: self))"
    }
}
