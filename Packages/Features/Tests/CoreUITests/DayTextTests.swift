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

    @Test(
        "writes a day in a few characters",
        arguments: [(28, "Lunes 28"), (27, "Hoy"), (26, "Ayer"), (25, "Viernes 25")])
    func writesShort(number: Int, expected: String) throws {
        #expect(try DayText(Day(year: 2026, month: 12, day: number), today: today).shortText == expected)
    }

    @Test(
        "writes a day alone in full, with its year when it is not this one",
        arguments: [
            (2026, 12, 27, "Hoy"), (2026, 12, 26, "Ayer"), (2026, 11, 22, "Domingo 22 de noviembre"),
            (2025, 12, 31, "Miércoles 31 de diciembre de 2025"),
        ])
    func writesInFull(year: Int, month: Int, number: Int, expected: String) throws {
        #expect(try DayText(Day(year: year, month: month, day: number), today: today).textInFull == expected)
    }

    @Test(
        "writes a day inside a sentence, with its year when it is not this one",
        arguments: [
            (2026, 12, 27, "hoy"), (2026, 12, 26, "ayer"), (2026, 11, 22, "el 22 de noviembre"),
            (2025, 12, 31, "el 31 de diciembre de 2025"),
        ])
    func writesInSentence(year: Int, month: Int, number: Int, expected: String) throws {
        #expect(try DayText(Day(year: year, month: month, day: number), today: today).inSentence == expected)
    }

    @Test(
        "writes the date also of today and yesterday, with its year when it is not this one",
        arguments: [
            (2026, 12, 27, "27 de diciembre"), (2026, 12, 26, "26 de diciembre"),
            (2025, 12, 31, "31 de diciembre de 2025"),
        ])
    func writesDate(year: Int, month: Int, number: Int, expected: String) throws {
        #expect(try DayText(Day(year: year, month: month, day: number), today: today).date == expected)
    }

    @Test(
        "takes a capital at the start of a line, and only there",
        arguments: [
            (2026, 12, 27, "Hoy"), (2026, 12, 26, "Ayer"), (2026, 11, 22, "El 22 de noviembre"),
            (2025, 12, 31, "El 31 de diciembre de 2025"),
        ])
    func startsLine(year: Int, month: Int, number: Int, expected: String) throws {
        #expect(try DayText(Day(year: year, month: month, day: number), today: today).startingLine == expected)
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
