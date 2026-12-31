import CoreDomain
import CoreUI

extension MonthSentence {
    /// What Inicio says under the figure of a Month. Nil when there is nothing to say.
    func text(in month: Month, isClosed: Bool) -> String? {
        switch self {
        case .compared(let comparison): comparison.text(for: month, isCurrent: !isClosed)
        case .countingSince(let day): "Contando desde el \(day.number) de \(MonthText(day.month).inSentence)"
        case .soFar: "En lo que va de \(MonthText(month).inSentence)"
        case .noSentence: nil
        }
    }
}
