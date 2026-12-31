import CoreDomain
import CoreUI

extension AccountSpending {
    var count: String {
        MovementCountText(movements).text
    }

    var symbolName: String {
        isDeleted ? AccountLook.deletedSymbolName : AccountLook.symbolName(of: account.type)
    }

    var spokenRow: String {
        "\(account.name), \(count), \(MoneyText(spend).text)"
    }
}
