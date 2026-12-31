import CoreDomain
import Testing

/// "La última vez, hace 3 días" in `docs/product/copies.md` counts days of the calendar.
struct DaysSinceTests {
    @Test(
        "the days between two dates are those of the calendar, over Months and years",
        arguments: [
            ("2026-12-28", 0), ("2026-12-27", 1), ("2026-12-25", 3), ("2026-11-30", 28), ("2025-12-28", 365),
        ])
    func countsDays(earlier: String, days: Int) throws {
        let today = try Day(year: 2026, month: 12, day: 28)

        #expect(today.daysSince(try day(earlier)) == days)
    }

    @Test("a day after this one is zero days ago")
    func neverBelowZero() throws {
        let today = try Day(year: 2026, month: 12, day: 28)

        #expect(today.daysSince(try day("2026-12-31")) == 0)
    }

    private func day(_ text: String) throws -> Day {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        return try Day(year: parts[0], month: parts[1], day: parts[2])
    }
}
