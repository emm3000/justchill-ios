import CoreDomain
import Foundation

extension Day {
    /// The instant a date picker shows for this day.
    func noon(in timeZone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(
            from: DateComponents(year: month.year, month: month.number, day: number, hour: 12))
    }
}
