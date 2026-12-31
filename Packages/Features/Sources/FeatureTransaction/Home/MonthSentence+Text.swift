import CoreDomain
import CoreUI

extension MonthSentence {
    /// What Inicio says under the figure of the current Month. Nil when there is nothing to say.
    func text(in month: Month) -> String? {
        switch self {
        case .compared(.more(let amount)): "\(MoneyText(amount).text) más que hace un mes"
        case .compared(.less(let amount)): "\(MoneyText(amount).text) menos que hace un mes"
        case .compared(.same): "Lo mismo que hace un mes"
        case .countingSince(let day): "Contando desde el \(day.number) de \(MonthText(day.month).inSentence)"
        case .soFar: "En lo que va de \(MonthText(month).inSentence)"
        case .noSentence: nil
        }
    }
}
