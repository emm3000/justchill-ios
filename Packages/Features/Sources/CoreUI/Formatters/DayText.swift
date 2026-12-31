import CoreDomain
import Foundation

/// The name of a day of a Month, as it is written and as VoiceOver says it.
public struct DayText: Equatable, Sendable {
    private static let weekdays = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]

    /// "Hoy", "Ayer, sábado 26" or "Viernes 25".
    public let text: String
    /// "Hoy", "Ayer" or "Viernes 25".
    public let shortText: String
    /// "jueves 24 de diciembre", or "Hoy, domingo 27 de diciembre".
    public let spokenText: String
    /// "Hoy", "Ayer", "Domingo 22 de noviembre", or "Miércoles 31 de diciembre de 2025" when it is not this year.
    public let textInFull: String
    /// "hoy", "ayer", "el 22 de noviembre", or "el 31 de diciembre de 2025" when it is not this year.
    public let inSentence: String
    /// "22 de noviembre", also for today, or "31 de diciembre de 2025" when it is not this year.
    public let date: String

    public init(_ day: Day, today: Day) {
        let name = Self.weekdayAndNumber(of: day)
        let nameInFull = "\(name) de \(MonthText(day.month).inSentence)"
        let isThisYear = day.month.year == today.month.year
        let monthInSentence = "\(MonthText(day.month).inSentence)\(isThisYear ? "" : " de \(day.month.year)")"
        date = "\(day.number) de \(monthInSentence)"
        spokenText = day == today ? "Hoy, \(nameInFull)" : nameInFull
        if day == today {
            text = "Hoy"
            shortText = "Hoy"
            textInFull = "Hoy"
            inSentence = "hoy"
        } else if day == today.previous {
            text = "Ayer, \(name)"
            shortText = "Ayer"
            textInFull = "Ayer"
            inSentence = "ayer"
        } else {
            text = name.capitalized
            shortText = name.capitalized
            textInFull = "\(name.capitalized) de \(monthInSentence)"
            inSentence = "el \(date)"
        }
    }

    /// The same as `inSentence`, with its capital.
    public var startingLine: String {
        inSentence.prefix(1).uppercased() + inSentence.dropFirst()
    }

    private static func weekdayAndNumber(of day: Day) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let weekday = calendar.component(.weekday, from: day.noon(in: .gmt))
        return "\(weekdays[weekday - 1]) \(day.number)"
    }
}
