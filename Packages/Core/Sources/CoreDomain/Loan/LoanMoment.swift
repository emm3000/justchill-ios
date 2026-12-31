import Foundation

public struct LoanMoment: Hashable, Sendable {
    public let day: Day?
    public let kept: OccurredAt?

    public init(day: Day? = nil, kept: OccurredAt? = nil) {
        self.day = day
        self.kept = kept
    }

    func occurredAt(now: Date, in timeZone: TimeZone) throws(DomainError) -> OccurredAt {
        let time = kept ?? OccurredAt(now, in: timeZone)
        let day = day ?? Day(time)
        guard day <= Day(now, in: timeZone) else { throw DomainError.occurredAfterToday }
        return OccurredAt(
            month: day.month, day: day.number, hour: time.hour, minute: time.minute, second: time.second)
    }
}
