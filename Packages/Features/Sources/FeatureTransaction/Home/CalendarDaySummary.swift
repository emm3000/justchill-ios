import CoreDomain
import CoreUI

/// What one day of the calendar shows, says and allows.
struct CalendarDaySummary {
    let day: Day
    /// Nil when nothing is noted on that day.
    let noted: MovementDay?
    let today: Day

    /// Also with only an Income, and after today.
    var canBeOpened: Bool {
        noted != nil
    }

    /// Nil when nothing was spent.
    var shortSpend: String? {
        noted?.spend.map { ShortAmountText($0).text }
    }

    /// "jueves 24 de diciembre, gastaste S/ 1,234.56". A day still to come with nothing is only its name.
    var spokenText: String {
        let name = DayText(day, today: today).spokenText
        guard let noted else { return day > today ? name : "\(name), nada anotado" }
        guard let spend = noted.spend else { return "\(name), no gastaste nada" }
        return "\(name), gastaste \(MoneyText(spend).text)"
    }
}
