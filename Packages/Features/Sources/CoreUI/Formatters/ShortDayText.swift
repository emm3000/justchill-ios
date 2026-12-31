import CoreDomain

public struct ShortDayText: Equatable, Sendable {
    private static let monthNames = [
        "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic",
    ]

    public let text: String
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

    public static func monthName(of month: Month) -> String {
        monthNames[month.number - 1]
    }
}
