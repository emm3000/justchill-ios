import CoreDomain
import Testing

@testable import CoreUI

/// The names of the month line, and each row of what VoiceOver says of it in `docs/product/home.md`.
struct MonthLineTextTests {
    private let fixture: MonthLineFixture

    init() throws {
        fixture = try MonthLineFixture()
    }

    @Test("a limit is named with its whole soles")
    func namesTheLimit() throws {
        #expect(try plain(fixture.makeText([], limitCents: 180_050).referenceName) == "Límite S/ 1,800")
    }

    @Test("the Month before is named, and with nothing spent in it there is no name")
    func namesTheMonthBefore() throws {
        #expect(try fixture.makeText([spend(100, day: 1, month: 11)]).referenceName == "Noviembre")
        #expect(try fixture.makeText([]).referenceName == nil)
    }

    @Test("only on the first day the dot has a name")
    func namesTheDot() throws {
        #expect(try fixture.makeText([spend(100, day: 27)], first: fixture.today).dotName == "Tu línea empieza aquí")
        #expect(try fixture.makeText([spend(100, day: 27)]).dotName == nil)
    }

    @Test("the ends are the first and the last day of the Month")
    func namesTheEnds() throws {
        let ends = try fixture.makeText([], month: 11).ends

        #expect(ends.first == "1 nov")
        #expect(ends.last == "30 nov")
    }

    @Test(
        "the current Month is compared up to today",
        arguments: [
            (130_000, 115_750, "Llevas S/ 1,157.50 gastados al 27 de diciembre, S/ 142.50 menos que hace un mes"),
            (1_000, 1_001, "Llevas S/ 10.01 gastados al 27 de diciembre, S/ 0.01 más que hace un mes"),
            (1_000, 1_000, "Llevas S/ 10.00 gastados al 27 de diciembre, lo mismo que hace un mes"),
        ] as [(Int64, Int64, String)])
    func saysTheComparison(november: Int64, december: Int64, text: String) throws {
        let movements = [try spend(november, day: 1, month: 11), try spend(december, day: 1)]

        #expect(try spoken(movements) == text)
    }

    @Test("with no limit, a Movement dated after today is not said")
    func leavesOutFuture() throws {
        let movements = [try spend(1_000, day: 1), try spend(500, day: 28)]

        #expect(try spoken(movements)?.hasPrefix("Llevas S/ 10.00 gastados al 27 de diciembre") == true)
    }

    @Test("on the first day it says since when it counts")
    func saysTheFirstDay() throws {
        #expect(
            try spoken([spend(1_200, day: 27)], first: fixture.today)
                == "Llevas S/ 12.00 gastados al 27 de diciembre, contando desde el 27 de diciembre")
    }

    @Test("with nothing to compare it says only what was spent")
    func saysOnlyTheSpend() throws {
        let first = try Day(year: 2026, month: 11, day: 28)

        #expect(try spoken([spend(6_200, day: 1)], first: first) == "Llevas S/ 62.00 gastados al 27 de diciembre")
    }

    @Test("over the limit it says by how much, with what is dated after today")
    func saysWhatWentOver() throws {
        let movements = [try spend(100_000, day: 1), try spend(88_640, day: 28)]

        #expect(
            try spoken(movements, limitCents: 180_000)
                == "Llevas S/ 1,886.40 gastados en diciembre. Tu límite es S/ 1,800 y te pasaste S/ 86.40")
    }

    @Test("under the limit it says what is left, also on the first day", arguments: [true, false])
    func saysWhatIsLeft(isFirstDay: Bool) throws {
        #expect(
            try spoken([spend(115_750, day: 27)], limitCents: 180_000, first: isFirstDay ? fixture.today : nil)
                == "Llevas S/ 1,157.50 gastados en diciembre. Tu límite es S/ 1,800 y te quedan S/ 642.50")
    }

    @Test(
        "a closed Month is compared whole",
        arguments: [
            (148_000, "Gastaste S/ 1,590.00 en noviembre, S/ 110.00 más que en octubre"),
            (170_000, "Gastaste S/ 1,590.00 en noviembre, S/ 110.00 menos que en octubre"),
            (159_000, "Gastaste S/ 1,590.00 en noviembre, lo mismo que en octubre"),
        ] as [(Int64, String)])
    func saysAClosedMonth(october: Int64, text: String) throws {
        #expect(try spoken([spend(october, day: 1, month: 10), november], month: 11) == text)
    }

    @Test("a closed Month with nothing to compare says only what was spent")
    func saysOnlyTheSpendOfAClosedMonth() throws {
        let first = try Day(year: 2026, month: 11, day: 1)

        #expect(try spoken([november], month: 11, first: first) == "Gastaste S/ 1,590.00 en noviembre")
    }

    @Test(
        "a closed Month with a limit is held against it",
        arguments: [
            (180_000, "Gastaste S/ 1,590.00 en noviembre, S/ 210.00 menos que tu límite de S/ 1,800"),
            (150_000, "Gastaste S/ 1,590.00 en noviembre, S/ 90.00 más que tu límite de S/ 1,500"),
            (159_000, "Gastaste S/ 1,590.00 en noviembre, lo mismo que tu límite de S/ 1,590"),
        ] as [(Int64, String)])
    func saysAClosedMonthWithALimit(limitCents: Int64, text: String) throws {
        #expect(try spoken([november], month: 11, limitCents: limitCents) == text)
    }

    private var november: Movement {
        get throws { try spend(159_000, day: 27, month: 11) }
    }

    private func spend(_ cents: Int64, day: Int, month: Int = 12) throws -> Movement {
        try fixture.makeSpend(cents: cents, month: month, day: day)
    }

    private func spoken(
        _ movements: [Movement], month: Int = 12, limitCents: Int64? = nil, first: Day? = nil
    ) throws -> String? {
        try plain(fixture.makeText(movements, month: month, limitCents: limitCents, first: first).spokenText)
    }

    /// With a usual space after the symbol.
    private func plain(_ text: String?) -> String? {
        text?.replacing("\u{00A0}", with: " ")
    }
}
