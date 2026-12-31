import CoreDomain
import Testing

@testable import FeatureTransaction

struct MonthSentenceTextTests {
    private let november: Month
    private let december: Month

    init() throws {
        november = try Month(year: 2026, month: 11)
        december = try Month(year: 2026, month: 12)
    }

    @Test("spending more than a month ago says how much more")
    func saysMore() throws {
        #expect(
            text(of: .compared(.more(try Amount(cents: 1))), in: december, isClosed: false)
                == "S/\u{00A0}0.01 más que hace un mes")
    }

    @Test("spending less than a month ago says how much less")
    func saysLess() throws {
        #expect(
            text(of: .compared(.less(try Amount(cents: 14_250))), in: december, isClosed: false)
                == "S/\u{00A0}142.50 menos que hace un mes")
    }

    @Test("spending the same as a month ago says so")
    func saysSame() {
        #expect(text(of: .compared(.same), in: december, isClosed: false) == "Lo mismo que hace un mes")
    }

    @Test("a ledger that starts today says since when it counts")
    func saysSinceWhen() throws {
        let today = try Day(year: 2026, month: 12, day: 27)

        #expect(
            text(of: .countingSince(today), in: december, isClosed: false)
                == "Contando desde el 27 de diciembre")
    }

    @Test("a ledger too young to compare names the Month")
    func namesMonth() {
        #expect(text(of: .soFar, in: december, isClosed: false) == "En lo que va de diciembre")
    }

    @Test("a closed Month that spent more than the one before says how much more")
    func saysMoreThanMonthBefore() throws {
        #expect(
            text(of: .compared(.more(try Amount(cents: 11_000))), in: november, isClosed: true)
                == "S/\u{00A0}110.00 más que en octubre")
    }

    @Test("a closed Month that spent less than the one before says how much less")
    func saysLessThanMonthBefore() throws {
        #expect(
            text(of: .compared(.less(try Amount(cents: 11_000))), in: november, isClosed: true)
                == "S/\u{00A0}110.00 menos que en octubre")
    }

    @Test("a closed Month that spent the same as the one before says so")
    func saysSameAsMonthBefore() {
        #expect(
            text(of: .compared(.same), in: november, isClosed: true) == "Lo mismo que en octubre")
    }

    @Test("a closed January is compared with December")
    func comparesAcrossTheYear() throws {
        let january = try Month(year: 2026, month: 1)

        #expect(text(of: .compared(.same), in: january, isClosed: true) == "Lo mismo que en diciembre")
    }

    private func text(of sentence: MonthSentence, in month: Month, isClosed: Bool) -> String? {
        sentence.text(in: month, spend: .zero, isClosed: isClosed)
    }
}
