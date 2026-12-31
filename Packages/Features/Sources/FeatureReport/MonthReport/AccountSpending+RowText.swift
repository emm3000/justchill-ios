import CoreDomain
import CoreUI

/// The words and the symbol of a row of "Con qué pagaste".
extension AccountSpending {
    var count: String {
        MovementCountText(movements).text
    }

    var symbolName: String {
        isDeleted ? AccountLook.deletedSymbolName : AccountLook.symbolName(of: account.type)
    }

    /// What VoiceOver says.
    var spokenRow: String {
        "\(account.name), \(count), \(MoneyText(spend).text)"
    }
}
