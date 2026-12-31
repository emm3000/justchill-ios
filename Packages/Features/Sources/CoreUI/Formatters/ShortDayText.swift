import CoreDomain
import Foundation

/// A day said in a few characters: "Hoy", "Ayer" or "25 dic", with no year.
public struct ShortDayText: Equatable, Sendable {
    private static let monthNames = [
        "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic",
    ]

    public let text: String

    public init(_ day: Day, today: Day) {
        if day == today {
            text = "Hoy"
        } else if Self.isDayBefore(day, today) {
            text = "Ayer"
        } else {
            text = "\(day.number) \(Self.monthNames[day.month.number - 1])"
        }
    }

    private static func isDayBefore(_ day: Day, _ today: Day) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let components = DateComponents(year: day.month.year, month: day.month.number, day: day.number)
        guard let start = calendar.date(from: components),
            let next = calendar.date(byAdding: .day, value: 1, to: start)
        else { return false }
        return Day(next, in: .gmt) == today
    }
}
