import Foundation

/// The day and hour of a Loan or a Payment, as its pad or its page has them.
public struct LoanMoment: Hashable, Sendable {
    /// Nil until the person picks a day.
    public let day: Day?
    /// What is already stored, or what "Deshacer" brought back: its hour stays, and its day too if none is picked.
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
