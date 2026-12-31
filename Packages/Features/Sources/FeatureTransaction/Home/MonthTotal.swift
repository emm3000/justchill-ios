import CoreDomain
import CoreUI

struct MonthTotal: Equatable {
    let name: String
    let money: MoneyText
}

extension MonthAnswer {
    var totals: [MonthTotal] {
        let entered = income.map { MonthTotal(name: "Entró", money: MoneyText($0.total, sign: .positive)) }
        if leftToSpend != nil {
            return [MonthTotal(name: "Gastaste", money: MoneyText(spend)), entered].compactMap { $0 }
        }
        return [entered, income.map { MonthTotal(name: "Diferencia", money: MoneyText($0.net)) }].compactMap { $0 }
    }
}
