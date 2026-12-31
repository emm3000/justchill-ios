import CoreDomain
import Foundation

public struct DayText: Equatable, Sendable {
    private static let weekdays = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]

    public let text: String
    public let shortText: String
    public let spokenText: String
    public let textInFull: String
    public let inSentence: String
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
