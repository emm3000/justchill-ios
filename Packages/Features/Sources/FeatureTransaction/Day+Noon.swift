import CoreDomain
import Foundation

extension Day {
    /// The instant a date picker shows for this day.
    func noon(in zone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(
            from: DateComponents(year: month.year, month: month.number, day: number, hour: 12))
    }
}
