import CoreDomain
import CoreUI

extension ClosingSentence {
    var text: String {
        switch self {
        case .spentMore(let over):
            "Gastaste \(MoneyText(over).text) más de lo que entró."
        case .spentAll:
            "Gastaste todo lo que entró."
        case .ofEveryHundred(let spent, let kept):
            """
            De cada \(SolesText(100).text) que entraron, gastaste \(SolesText(Int64(spent)).text) \
            y te quedaron \(SolesText(Int64(kept)).text).
            """
        }
    }
}
