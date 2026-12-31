import CoreDomain
import Testing

struct MonthWeeksTests {
    @Test("a week goes from Monday to Sunday, with empty places outside the Month")
    func startsWeeksOnMonday() throws {
        // 1 December 2026 is a Tuesday, and the 31st a Thursday.
        let weeks = try Month(year: 2026, month: 12).weeks

        #expect(
            weeks.map(numbers) == [
                [nil, 1, 2, 3, 4, 5, 6],
                [7, 8, 9, 10, 11, 12, 13],
                [14, 15, 16, 17, 18, 19, 20],
                [21, 22, 23, 24, 25, 26, 27],
                [28, 29, 30, 31, nil, nil, nil],
            ])
    }

    @Test("a Month that starts on a Sunday leaves six empty places before it")
    func startsOnSunday() throws {
        // 1 November 2026 is a Sunday.
        let weeks = try Month(year: 2026, month: 11).weeks

        #expect(weeks.first.map(numbers) == [nil, nil, nil, nil, nil, nil, 1])
        #expect(weeks.last.map(numbers) == [30, nil, nil, nil, nil, nil, nil])
    }

    @Test("a Month that starts on Monday and ends on Sunday has no empty place")
    func fillsWholeWeeks() throws {
        // February 2027 goes from a Monday to a Sunday, in 28 days.
        let weeks = try Month(year: 2027, month: 2).weeks

        #expect(weeks.count == 4)
        #expect(weeks.joined().compactMap { $0 }.count == 28)
    }

    private func numbers(_ week: [Day?]) -> [Int?] {
        week.map { $0?.number }
    }
}
