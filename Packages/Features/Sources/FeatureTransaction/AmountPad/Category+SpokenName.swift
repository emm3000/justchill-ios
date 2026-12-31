import CoreDomain
import CoreUI

extension CoreDomain.Category {
    func spokenName(saving amount: Amount) -> String {
        guard amount > .zero else { return name }
        return "Guardar \(MoneyText(amount).text) en \(name)"
    }
}
