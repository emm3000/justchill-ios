import Foundation

extension Month {
    private static let daysInWeek = 7
    /// The system counts weekdays from Sunday, which is 1.
    private static let systemMonday = 2

    /// The rows of its calendar, from Monday to Sunday. A place with no day of this Month is nil.
    public var weeks: [[Day?]] {
        let days = (1...length).map { Day(OccurredAt(month: self, day: $0, hour: 0, minute: 0, second: 0)) }
        let before: [Day?] = Array(repeating: nil, count: daysBeforeFirst)
        let daysInLastWeek = (before.count + days.count) % Self.daysInWeek
        let after: [Day?] = Array(repeating: nil, count: (Self.daysInWeek - daysInLastWeek) % Self.daysInWeek)
        let places = before + days + after
        return stride(from: 0, to: places.count, by: Self.daysInWeek).map {
            Array(places[$0..<$0 + Self.daysInWeek])
        }
    }

    /// How many days of its first week, counted from Monday, belong to the Month before.
    private var daysBeforeFirst: Int {
        let calendar = Calendar.wallClock(in: .gmt)
        let first = Day(OccurredAt(month: self, day: 1, hour: 0, minute: 0, second: 0)).noon(in: .gmt)
        return (calendar.component(.weekday, from: first) - Self.systemMonday + Self.daysInWeek) % Self.daysInWeek
    }
}
