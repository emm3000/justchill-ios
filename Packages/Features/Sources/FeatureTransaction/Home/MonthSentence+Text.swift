import CoreDomain
import CoreUI

extension MonthSentence {
    /// What Inicio says under the figure of a Month. Nil when there is nothing to say.
    func text(in month: Month, isClosed: Bool) -> String? {
        let before = isClosed ? "en \(MonthText(month.previous).inSentence)" : "hace un mes"
        return switch self {
        case .compared(.more(let amount)): "\(MoneyText(amount).text) más que \(before)"
        case .compared(.less(let amount)): "\(MoneyText(amount).text) menos que \(before)"
        case .compared(.same): "Lo mismo que \(before)"
        case .countingSince(let day): "Contando desde el \(day.number) de \(MonthText(day.month).inSentence)"
        case .soFar: "En lo que va de \(MonthText(month).inSentence)"
        case .noSentence: nil
        }
    }
}
