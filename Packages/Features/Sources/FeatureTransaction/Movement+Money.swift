import CoreDomain
import CoreUI

extension Movement {
    /// Its Amount as a row and its page write it: with `+` for an Income, and no sign for a Spend.
    var money: MoneyText {
        switch type {
        case .income: MoneyText(amount, sign: .positive)
        case .spend: MoneyText(amount)
        }
    }
}
