import CoreDomain
import CoreUI
import Testing

struct MonthTextTests {
    private let today: Day

    init() throws {
        today = try Day(year: 2026, month: 12, day: 27)
    }

    @Test(
        "a sentence names the Month in lower case",
        arguments: [
            (1, "enero"), (2, "febrero"), (3, "marzo"), (4, "abril"), (5, "mayo"), (6, "junio"),
            (7, "julio"), (8, "agosto"), (9, "septiembre"), (10, "octubre"), (11, "noviembre"), (12, "diciembre"),
        ])
    func namesMonthInSentence(number: Int, expected: String) throws {
        #expect(try MonthText(Month(year: 2026, month: number)).inSentence == expected)
    }

    @Test(
        "a title has the year only when it is not this one", arguments: [(2026, "Diciembre"), (2025, "Diciembre 2025")])
    func namesMonthInTitle(year: Int, expected: String) throws {
        #expect(try MonthText(Month(year: year, month: 12)).title(today: today) == expected)
    }

    @Test("a Month is read in full with its year, this year too")
    func namesMonthInFull() throws {
        #expect(try MonthText(Month(year: 2026, month: 11)).withYear == "Noviembre 2026")
    }

    @Test(
        "a short name has three letters",
        arguments: [
            (1, "Ene"), (2, "Feb"), (3, "Mar"), (4, "Abr"), (5, "May"), (6, "Jun"),
            (7, "Jul"), (8, "Ago"), (9, "Sep"), (10, "Oct"), (11, "Nov"), (12, "Dic"),
        ])
    func shortensMonth(number: Int, expected: String) throws {
        #expect(try MonthText(Month(year: 2026, month: number)).short(today: today) == expected)
    }

    @Test("a short name from another year has that year")
    func shortensMonthOfAnotherYear() throws {
        #expect(try MonthText(Month(year: 2025, month: 12)).short(today: today) == "Dic 2025")
    }

    @Test("a short name can go without its year")
    func shortensMonthWithoutYear() throws {
        #expect(try MonthText(Month(year: 2025, month: 9)).shortName == "Sep")
    }

    @Test(
        "a sentence can say the year when it is not this one",
        arguments: [(2026, "diciembre"), (2025, "diciembre 2025")])
    func namesMonthInSentenceWithYear(year: Int, expected: String) throws {
        #expect(try MonthText(Month(year: year, month: 12)).inSentence(today: today) == expected)
    }
}
