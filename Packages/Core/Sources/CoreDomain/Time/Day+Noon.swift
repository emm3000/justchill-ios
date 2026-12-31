import Foundation

extension Day {
    /// The instant that stands for this day where an instant is asked for, as a date picker does.
    public func noon(in timeZone: TimeZone) -> Date {
        let components = DateComponents(year: month.year, month: month.number, day: number, hour: 12)
        guard let noon = Calendar.wallClock(in: timeZone).date(from: components) else {
            preconditionFailure("The calendar has every Day")
        }
        return noon
    }
}
