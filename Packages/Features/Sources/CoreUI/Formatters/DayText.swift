import CoreDomain
import Foundation

/// The name of a day in a Month's list: "Hoy", "Ayer, sábado 26" or "Viernes 25".
public struct DayText: Equatable, Sendable {
    private static let weekdays = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]

    public let text: String

    public init(_ day: Day, today: Day) {
        let name = Self.weekdayAndNumber(of: day)
        if day == today {
            text = "Hoy"
        } else if day == today.previous {
            text = "Ayer, \(name)"
        } else {
            text = name.capitalized
        }
    }

    private static func weekdayAndNumber(of day: Day) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let components = DateComponents(year: day.month.year, month: day.month.number, day: day.number)
        guard let date = calendar.date(from: components) else { return "\(day.number)" }
        return "\(weekdays[calendar.component(.weekday, from: date) - 1]) \(day.number)"
    }
}
