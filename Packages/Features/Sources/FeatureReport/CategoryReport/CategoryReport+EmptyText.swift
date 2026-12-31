import CoreDomain
import CoreUI

extension CategoryReport {
    /// In place of the rows, when there are none.
    func nothingSpentText(today: Day) -> String {
        let name = MonthText(month).inSentence(today: today)
        return isCurrent ? "Aún no hay gastos aquí en \(name)." : "No hay gastos aquí en \(name)."
    }
}
