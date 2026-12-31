import CoreDomain
import CoreTesting
import Foundation
import Testing

/// The fake writes the current Month as the database does.
struct InMemoryMonthlyLimitTests {
    @Test("the fake replaces the current Month and drops the later ones")
    func writesTheCurrentMonth() async throws {
        let amount = try Amount(cents: 150_000)
        let november = try Month(year: 2026, month: 11)
        let repository = InMemoryMonthlyLimitRepository(
            changes: [
                MonthlyLimitChange(month: november, amount: amount),
                MonthlyLimitChange(month: november.next, amount: amount),
            ],
            clock: try FixedClock("2026-11-15T17:00:00Z"),
            timeZone: try .fixture("America/Lima")
        )

        try await repository.removeLimit()

        #expect(repository.stored == [MonthlyLimitChange(month: november, amount: nil)])
    }
}
