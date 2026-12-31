import CoreDomain
import CoreUI

extension MonthSentence {
    /// What Inicio says under the figure of a Month in which `spend` was spent. Nil when there is nothing to say.
    func text(in month: Month, spend: Amount, isClosed: Bool) -> String? {
        switch self {
        case .compared(let comparison): comparison.text(for: month, isCurrent: !isClosed)
        case .countingSince(let day): "Contando desde el \(day.number) de \(MonthText(day.month).inSentence)"
        case .soFar: "En lo que va de \(MonthText(month).inSentence)"
        case .noSentence: nil
        case .spentOfLimit(let limit): "Gastaste \(MoneyText(spend).text) de \(SolesText(limit: limit).text)"
        case .lastDay: "Para hoy, el último día del mes"
        case .eachDay(let amount): "\(MoneyText(amount).text) por día hasta el \(month.length)"
        case .comparedToLimit(let comparison, let limit): comparison.text(forLimit: limit)
        }
    }
}
