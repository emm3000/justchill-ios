import CoreDomain
import CoreUI

extension Person {
    func spokenName(saving amount: Amount, _ direction: LoanDirection) -> String {
        guard amount > .zero else { return name }
        return "Guardar \(MoneyText(amount).text) \(direction.loanGiven(with: self))"
    }
}
