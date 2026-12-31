import CoreDomain
import Testing

@testable import FeatureTransaction

struct MonthSentenceTextTests {
    private let december: Month

    init() throws {
        december = try Month(year: 2026, month: 12)
    }

    @Test("spending more than a month ago says how much more")
    func saysMore() throws {
        #expect(
            MonthSentence.compared(.more(try Amount(cents: 1))).text(in: december)
                == "S/\u{00A0}0.01 más que hace un mes")
    }

    @Test("spending less than a month ago says how much less")
    func saysLess() throws {
        #expect(
            MonthSentence.compared(.less(try Amount(cents: 14_250))).text(in: december)
                == "S/\u{00A0}142.50 menos que hace un mes")
    }

    @Test("spending the same as a month ago says so")
    func saysSame() {
        #expect(MonthSentence.compared(.same).text(in: december) == "Lo mismo que hace un mes")
    }

    @Test("a ledger that starts today says since when it counts")
    func saysSinceWhen() throws {
        let today = try Day(year: 2026, month: 12, day: 27)

        #expect(MonthSentence.countingSince(today).text(in: december) == "Contando desde el 27 de diciembre")
    }

    @Test("a ledger too young to compare names the Month")
    func namesMonth() {
        #expect(MonthSentence.soFar.text(in: december) == "En lo que va de diciembre")
    }
}
