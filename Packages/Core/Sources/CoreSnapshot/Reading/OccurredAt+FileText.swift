import CoreDomain

extension OccurredAt {
    /// From `2026-12-14T13:05:20`. The seconds can be missing, and a fraction of one is dropped.
    init?(fileText: String) {
        let dayAndTime = fileText.split(separator: "T", omittingEmptySubsequences: false)
        guard
            dayAndTime.count == 2,
            let day = dayAndTime[0].numbers(separatedBy: "-", lengths: [4, 2, 2]),
            let time = OccurredAt.hourMinuteAndSecond(dayAndTime[1]),
            let occurredAt = try? OccurredAt(
                year: day[0], month: day[1], day: day[2], hour: time[0], minute: time[1], second: time[2])
        else { return nil }
        self = occurredAt
    }

    private static func hourMinuteAndSecond(_ text: Substring) -> [Int]? {
        if let hourAndMinute = text.numbers(separatedBy: ":", lengths: [2, 2]) {
            return hourAndMinute + [0]
        }
        let wholeAndFraction = text.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard wholeAndFraction.dropFirst().allSatisfy(\.isDigits) else { return nil }
        return wholeAndFraction[0].numbers(separatedBy: ":", lengths: [2, 2, 2])
    }
}
