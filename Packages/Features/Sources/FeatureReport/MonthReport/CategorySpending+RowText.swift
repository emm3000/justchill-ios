import CoreDomain
import CoreUI

/// The words of a row of "En qué se fue".
extension CategorySpending {
    var name: String {
        category.nameOrNone
    }

    var share: String {
        PercentageText(percentage).text
    }

    /// What VoiceOver says.
    var spokenRow: String {
        "\(name), \(share), \(MoneyText(spend).text)"
    }
}
