import Foundation

extension Day {
    /// How many days of the calendar went by since `earlier`. Zero when it is not earlier.
    public func daysSince(_ earlier: Day) -> Int {
        let days = Calendar.wallClock(in: .gmt).dateComponents(
            [.day], from: earlier.noon(in: .gmt), to: noon(in: .gmt))
        return max(0, days.day ?? 0)
    }
}
