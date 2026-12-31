import CoreDomain
import CoreUI

/// What Inicio says about a Month in which nothing was noted.
struct EmptyMonthText {
    let title: String
    let detail: String

    init(_ month: Month, isClosed: Bool) {
        let name = MonthText(month).inSentence
        title = isClosed ? "No anotaste nada en \(name)" : "Aún no hay nada en \(name)"
        detail =
            isClosed
            ? "Elige otro mes para ver tus gastos día por día."
            : "Lo que anotes este mes aparecerá aquí, día por día."
    }
}
