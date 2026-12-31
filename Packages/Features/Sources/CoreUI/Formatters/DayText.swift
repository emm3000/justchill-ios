import CoreDomain
import Foundation

/// The name of a day of a Month, as it is written and as VoiceOver says it.
public struct DayText: Equatable, Sendable {
    private static let weekdays = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]

    /// "Hoy", "Ayer, sábado 26" or "Viernes 25".
    public let text: String
    /// "jueves 24 de diciembre", or "Hoy, domingo 27 de diciembre".
    public let spokenText: String
    /// "Hoy", "Ayer", "Domingo 22 de noviembre", or "Miércoles 31 de diciembre de 2025" when it is not this year.
    public let textInFull: String

    public init(_ day: Day, today: Day) {
        let name = Self.weekdayAndNumber(of: day)
        let nameInFull = "\(name) de \(MonthText(day.month).inSentence)"
        spokenText = day == today ? "Hoy, \(nameInFull)" : nameInFull
        if day == today {
            text = "Hoy"
            textInFull = "Hoy"
        } else if day == today.previous {
            text = "Ayer, \(name)"
            textInFull = "Ayer"
        } else {
            text = name.capitalized
            let year = day.month.year == today.month.year ? "" : " de \(day.month.year)"
            textInFull = "\(name.capitalized) de \(MonthText(day.month).inSentence)\(year)"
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
