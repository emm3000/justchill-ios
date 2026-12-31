import CoreDomain
import CoreUI

struct CalendarDaySummary {
    let day: Day
    let noted: MovementDay?
    let today: Day

    var canBeOpened: Bool {
        noted != nil
    }

    var shortSpend: String? {
        noted?.spend.map { ShortAmountText($0).text }
    }

    var spokenText: String {
        let name = DayText(day, today: today).spokenText
        guard let noted else { return day > today ? name : "\(name), nada anotado" }
        guard let spend = noted.spend else { return "\(name), no gastaste nada" }
        return "\(name), gastaste \(MoneyText(spend).text)"
    }
}
