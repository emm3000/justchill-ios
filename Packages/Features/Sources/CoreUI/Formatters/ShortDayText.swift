import CoreDomain

/// A day said in a few characters.
public struct ShortDayText: Equatable, Sendable {
    private static let monthNames = [
        "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic",
    ]

    /// "Hoy", "Ayer" or "25 dic", with no year.
    public let text: String
    /// "25 dic" also for today, or "31 dic 2025" when it is not this year.
    public let date: String

    public init(_ day: Day, today: Day) {
        let numberAndMonth = "\(day.number) \(Self.monthName(of: day.month))"
        date = day.month.year == today.month.year ? numberAndMonth : "\(numberAndMonth) \(day.month.year)"
        if day == today {
            text = "Hoy"
        } else if day == today.previous {
            text = "Ayer"
        } else {
            text = numberAndMonth
        }
    }

    /// "dic"
    public static func monthName(of month: Month) -> String {
        monthNames[month.number - 1]
    }
}
