import CoreDomain
import CoreUI

/// When a copy was made: "15 dic, 21:40", or "15 dic 2025, 9:05" when it was not this year.
struct MomentText: Equatable {
    let text: String

    init(_ moment: OccurredAt, today: Day) {
        let minute = "\(moment.minute < 10 ? "0" : "")\(moment.minute)"
        text = "\(ShortDayText(Day(moment), today: today).date), \(moment.hour):\(minute)"
    }
}
