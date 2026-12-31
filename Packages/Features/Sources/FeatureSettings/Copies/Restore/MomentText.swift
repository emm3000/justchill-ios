import CoreDomain
import CoreUI

struct MomentText: Equatable {
    let text: String

    init(_ moment: OccurredAt, today: Day) {
        let minute = "\(moment.minute < 10 ? "0" : "")\(moment.minute)"
        text = "\(ShortDayText(Day(moment), today: today).date), \(moment.hour):\(minute)"
    }
}
