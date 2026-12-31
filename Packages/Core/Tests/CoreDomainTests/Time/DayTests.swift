import CoreDomain
import CoreTesting
import Testing

struct DayTests {
    @Test(
        "the day before the first of a Month is the last of the Month before",
        arguments: [
            (2026, 1, 31), (2026, 2, 28), (2026, 3, 31), (2026, 4, 30), (2026, 5, 31), (2026, 6, 30),
            (2026, 7, 31), (2026, 8, 31), (2026, 9, 30), (2026, 10, 31), (2026, 11, 30), (2026, 12, 31),
            (2028, 2, 29), (2100, 2, 28), (2000, 2, 29),
        ])
    func goesBackToTheMonthBefore(year: Int, month: Int, last: Int) throws {
        let first = Day(try Month(year: year, month: month).next.start)

        #expect(try first.previous == day(year, month, last))
    }

    @Test("the day before stays in the Month")
    func goesBackInTheMonth() throws {
        #expect(try day(2026, 12, 27).previous == day(2026, 12, 26))
    }

    @Test("the instant that stands for a day is its noon where the person is")
    func standsAtNoon() throws {
        let noon = try day(2026, 12, 28).noon(in: .fixture("America/Lima"))

        #expect(noon == (try FixedClock("2026-12-28T17:00:00Z").now))
    }
}
