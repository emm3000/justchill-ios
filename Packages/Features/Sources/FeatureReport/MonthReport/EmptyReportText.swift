import CoreDomain
import CoreUI

/// What takes the place of the Categories in a Month with nothing noted.
struct EmptyReportText {
    let title: String
    let detail: String

    init(_ month: Month, isCurrent: Bool) {
        title = MonthText(month).nothingNoted(isCurrent: isCurrent)
        detail =
            isCurrent
            ? "Con tu primer gasto del mes verás aquí en qué se va tu plata."
            : "Elige otro mes para ver en qué se fue tu plata."
    }
}
