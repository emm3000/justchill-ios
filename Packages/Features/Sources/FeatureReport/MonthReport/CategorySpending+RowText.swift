import CoreDomain
import CoreUI

extension CategorySpending {
    var name: String {
        category.nameOrNone
    }

    var share: String {
        PercentageText(percentage).text
    }

    var spokenRow: String {
        "\(name), \(share), \(MoneyText(spend).text)"
    }
}
