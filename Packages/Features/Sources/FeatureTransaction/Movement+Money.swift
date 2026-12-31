import CoreDomain
import CoreUI

extension Movement {
    var money: MoneyText {
        switch type {
        case .income: MoneyText(amount, sign: .positive)
        case .spend: MoneyText(amount)
        }
    }
}
