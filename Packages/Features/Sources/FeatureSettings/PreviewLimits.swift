#if DEBUG
import CoreDomain
import CoreTesting
import Foundation

/// The limit that the previews of Ajustes show.
enum PreviewLimits {
    static let clock = FixedClock(now: Date(timeIntervalSince1970: 1_798_372_800))

    static func repository(
        cents: Int64?, readFailure: DomainError? = nil, withholdsReads: Bool = false
    ) -> InMemoryMonthlyLimitRepository {
        let change = MonthlyLimitChange(
            month: Day(clock.now, in: .gmt).month, amount: cents.flatMap { try? Amount(cents: $0) })
        return InMemoryMonthlyLimitRepository(
            changes: [change], clock: clock, timeZone: .gmt, readFailure: readFailure, withholdsReads: withholdsReads)
    }
}
#endif
