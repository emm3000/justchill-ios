import Foundation

/// A day of the calendar, with no time.
public struct Day: Hashable, Comparable, Sendable {
    public let month: Month
    public let number: Int

    public init(year: Int, month: Int, day: Int) throws(DomainError) {
        self.init(try OccurredAt(year: year, month: month, day: day, hour: 0, minute: 0, second: 0))
    }

    public init(_ instant: Date, in zone: TimeZone) {
        self.init(OccurredAt(instant, in: zone))
    }

    private init(_ occurredAt: OccurredAt) {
        month = occurredAt.month
        number = occurredAt.day
    }

    public static func < (lhs: Day, rhs: Day) -> Bool {
        (lhs.month.year, lhs.month.number, lhs.number) < (rhs.month.year, rhs.month.number, rhs.number)
    }
}
