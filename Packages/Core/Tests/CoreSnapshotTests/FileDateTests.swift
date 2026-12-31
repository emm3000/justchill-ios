import CoreDomain
import CoreTesting
import Testing

@testable import CoreSnapshot

/// `docs/product/copy-file.md`, "Date and time" and "A Month".
struct FileDateTests {
    @Test("a day of a leap year is read")
    func leapDay() throws {
        #expect(OccurredAt(fileText: "2028-02-29T00:00:59") == (try .fixture("2028-02-29 00:00:59")))
    }

    @Test(
        "a date and time of any other shape cannot be read",
        arguments: [
            "", "2026-12-14", "2026-12-14 13:05:20", "2026-12-14T13:05:20Z", "2026-12-14T13:05:20-05:00",
            "2026-12-14T13:05Z", "2026-12-14T1:05:20", "2026-12-14T13:5", "2026-12-14T13", "26-12-14T13:05:20",
            "02026-12-14T13:05:20", "2026-12-14T24:00:00", "2026-12-14T13:60:00", "2026-12-14T13:05:60",
            "2026-02-29T13:05:20", "2026-00-14T13:05:20", "2026-12-14T13:05:20.", "2026-12-14T13:05:20.9Z",
            "2026-12-14T13:05:20.9.1", "2026-12-14T13:05.5", "2026-12-14t13:05:20", " 2026-12-14T13:05:20",
            "2026-12-14T13:05:20\n", "+026-12-14T13:05:20", "2026-12-14T+3:05:20", "２０２６-12-14T13:05:20",
            "2026-12-14T13:05:", "2026--12-14T13:05",
        ])
    func unreadable(text: String) {
        #expect(OccurredAt(fileText: text) == nil)
    }

    @Test("a Month is four digits, a dash and two digits from 01 to 12")
    func month() throws {
        #expect(Month(fileText: "2026-07") == (try Month(year: 2026, month: 7)))
    }

    @Test(
        "any other text is not a Month",
        arguments: [
            "", "2026-7", "2026-13", "2026-00", "2026-07-01", "2026/07", "202607", "-026-07", "2026-+7", "2026-07 ",
            "２０２６-07",
        ])
    func notMonth(text: String) {
        #expect(Month(fileText: text) == nil)
    }
}
