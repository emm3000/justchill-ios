import CoreDomain
import Testing

@testable import FeatureTransaction

/// What a day of the calendar says, in `docs/product/home.md`. Today is Sunday 27 December 2026.
struct CalendarDaySummaryTests {
    private let fixture: HomeFixture
    private let today: Day

    init() throws {
        fixture = try HomeFixture()
        today = try Day(year: 2026, month: 12, day: 27)
    }

    @Test("a day with a Spend says how much")
    func speaksSpend() throws {
        let day = try makeDay(24, fixture.makeMovement(cents: 123_456, month: 12, day: 24))

        #expect(day.spokenText == "jueves 24 de diciembre, gastaste S/\u{00A0}1,234.56")
    }

    @Test("today starts with Hoy")
    func speaksToday() throws {
        let day = try makeDay(27, fixture.makeMovement(cents: 1_800, month: 12, day: 27))

        #expect(day.spokenText == "Hoy, domingo 27 de diciembre, gastaste S/\u{00A0}18.00")
    }

    @Test("a day with only an Income says that nothing was spent")
    func speaksOnlyIncome() throws {
        let day = try makeDay(24, fixture.makeMovement(.income, cents: 320_000, month: 12, day: 24))

        #expect(day.spokenText == "jueves 24 de diciembre, no gastaste nada")
    }

    @Test("a day with nothing says so")
    func speaksNothing() throws {
        #expect(try makeDay(24).spokenText == "jueves 24 de diciembre, nada anotado")
    }

    @Test("a day still to come with nothing says only its name")
    func speaksDayToCome() throws {
        #expect(try makeDay(28).spokenText == "lunes 28 de diciembre")
    }

    @Test("under a day goes what was spent, short")
    func shortensSpend() throws {
        let day = try makeDay(24, fixture.makeMovement(cents: 123_456, month: 12, day: 24))

        #expect(day.shortSpend == "1.2k")
    }

    @Test("under a day with only an Income there is no Amount")
    func hasNoAmountWithOnlyIncome() throws {
        let day = try makeDay(24, fixture.makeMovement(.income, cents: 320_000, month: 12, day: 24))

        #expect(day.shortSpend == nil)
    }

    @Test("a day with only an Income can be opened")
    func opensOnlyIncome() throws {
        #expect(try makeDay(24, fixture.makeMovement(.income, cents: 320_000, month: 12, day: 24)).canBeOpened)
    }

    @Test("a day after today with a Movement can be opened")
    func opensDayToCome() throws {
        #expect(try makeDay(28, fixture.makeMovement(cents: 900, month: 12, day: 28)).canBeOpened)
    }

    @Test("a day with nothing cannot be opened")
    func doesNotOpenEmptyDay() throws {
        #expect(try !makeDay(24).canBeOpened)
    }

    private func makeDay(_ number: Int, _ movement: Movement? = nil) throws -> CalendarDaySummary {
        let listed = movement.map { ListedMovement(movement: $0, category: nil, account: fixture.cashAccount) }
        return CalendarDaySummary(
            day: try Day(year: 2026, month: 12, day: number),
            noted: [listed].compactMap { $0 }.days.first,
            today: today
        )
    }
}
