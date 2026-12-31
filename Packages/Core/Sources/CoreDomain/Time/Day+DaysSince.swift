import Foundation

extension Day {
    public func daysSince(_ earlier: Day) -> Int {
        let days = Calendar.wallClock(in: .gmt).dateComponents(
            [.day], from: earlier.noon(in: .gmt), to: noon(in: .gmt))
        return max(0, days.day ?? 0)
    }
}
