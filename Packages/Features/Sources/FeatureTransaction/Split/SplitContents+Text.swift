import CoreDomain
import CoreUI

extension SplitContents {
    var amongText: String {
        guard !people.isEmpty else { return "¿Con quiénes fue?" }
        return "Entre \(people.count + 1), en partes \(hasChangedShare ? "distintas" : "iguales")"
    }
}

extension Split {
    var wayBackText: String {
        let debts = shares.others.count == 1 ? "la deuda" : "las \(shares.others.count) deudas"
        let amount = MoneyText(originalSpend.amount).text
        return "No hay Deshacer. Para volver atrás, pon otra vez \(amount) en el gasto y borra \(debts)."
    }
}
