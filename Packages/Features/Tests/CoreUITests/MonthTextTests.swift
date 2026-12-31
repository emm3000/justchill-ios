import CoreDomain
import CoreUI
import Testing

struct MonthTextTests {
    @Test(
        "a sentence names the Month in lower case",
        arguments: [
            (1, "enero"), (2, "febrero"), (3, "marzo"), (4, "abril"), (5, "mayo"), (6, "junio"),
            (7, "julio"), (8, "agosto"), (9, "septiembre"), (10, "octubre"), (11, "noviembre"), (12, "diciembre"),
        ])
    func namesMonthInSentence(number: Int, expected: String) throws {
        #expect(try MonthText(Month(year: 2026, month: number)).inSentence == expected)
    }

    @Test("a title starts with a capital")
    func namesMonthInTitle() throws {
        #expect(try MonthText(Month(year: 2026, month: 12)).title == "Diciembre")
    }
}
