import CoreDomain
import CoreUI
import Testing

struct DayTextTests {
    /// A Sunday.
    private let today: Day

    init() throws {
        today = try Day(year: 2026, month: 12, day: 27)
    }

    @Test("calls today Hoy")
    func namesToday() {
        #expect(DayText(today, today: today).text == "Hoy")
    }

    @Test("calls the day before today Ayer, with its weekday")
    func namesYesterday() throws {
        #expect(try DayText(Day(year: 2026, month: 12, day: 26), today: today).text == "Ayer, sábado 26")
    }

    @Test(
        "writes any other day as its weekday and its number, a day after today too",
        arguments: [
            (28, "Lunes 28"), (25, "Viernes 25"), (24, "Jueves 24"), (23, "Miércoles 23"),
            (22, "Martes 22"), (20, "Domingo 20"), (19, "Sábado 19"),
        ])
    func namesOtherDay(number: Int, expected: String) throws {
        #expect(try DayText(Day(year: 2026, month: 12, day: number), today: today).text == expected)
    }

    @Test("says a day in full, with its Month")
    func speaksDay() throws {
        #expect(try DayText(Day(year: 2026, month: 12, day: 24), today: today).spokenText == "jueves 24 de diciembre")
    }

    @Test("says Hoy before today's full name")
    func speaksToday() {
        #expect(DayText(today, today: today).spokenText == "Hoy, domingo 27 de diciembre")
    }
}
