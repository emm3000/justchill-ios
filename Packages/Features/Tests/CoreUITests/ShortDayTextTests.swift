import CoreDomain
import CoreUI
import Testing

struct ShortDayTextTests {
    @Test("calls today Hoy")
    func namesToday() throws {
        let today = try Day(year: 2026, month: 12, day: 30)

        #expect(ShortDayText(today, today: today).text == "Hoy")
    }

    @Test(
        "calls the day before today Ayer, across a Year too",
        arguments: [(2026, 12, 29, 2026, 12, 30), (2025, 12, 31, 2026, 1, 1)])
    func namesYesterday(year: Int, month: Int, day: Int, todayYear: Int, todayMonth: Int, todayDay: Int) throws {
        let today = try Day(year: todayYear, month: todayMonth, day: todayDay)

        #expect(try ShortDayText(Day(year: year, month: month, day: day), today: today).text == "Ayer")
    }

    @Test(
        "writes any other day as its number and its short month",
        arguments: [
            (1, "25 ene"), (2, "25 feb"), (3, "25 mar"), (4, "25 abr"), (5, "25 may"), (6, "25 jun"),
            (7, "25 jul"), (8, "25 ago"), (9, "25 sept"), (10, "25 oct"), (11, "25 nov"), (12, "25 dic"),
        ])
    func namesOtherDay(month: Int, expected: String) throws {
        let today = try Day(year: 2027, month: 3, day: 1)

        #expect(try ShortDayText(Day(year: 2026, month: month, day: 25), today: today).text == expected)
    }

    @Test(
        "writes the date of today and yesterday too, with its year when it is not this one",
        arguments: [
            (2026, 12, 28, "28 dic"), (2026, 12, 27, "27 dic"), (2026, 11, 22, "22 nov"), (2025, 12, 31, "31 dic 2025"),
        ])
    func writesDate(year: Int, month: Int, number: Int, expected: String) throws {
        let today = try Day(year: 2026, month: 12, day: 28)

        #expect(try ShortDayText(Day(year: year, month: month, day: number), today: today).date == expected)
    }
}
