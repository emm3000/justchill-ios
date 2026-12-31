import CoreDomain
import CoreUI

/// One of the lines under the answer of a Month.
struct MonthTotal: Equatable {
    let name: String
    let money: MoneyText
}

extension MonthAnswer {
    /// When the answer says what is left or went over, what was spent is here, and the Net is not. Otherwise the answer
    /// is what was spent.
    var totals: [MonthTotal] {
        let entered = income.map { MonthTotal(name: "Entró", money: MoneyText($0.total, sign: .positive)) }
        if leftToSpend != nil {
            return [MonthTotal(name: "Gastaste", money: MoneyText(spend)), entered].compactMap { $0 }
        }
        return [entered, income.map { MonthTotal(name: "Diferencia", money: MoneyText($0.net)) }].compactMap { $0 }
    }
}
