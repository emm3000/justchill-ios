import CoreDomain
import Testing

/// The Month is November 2026 and today is 27 December, unless a test says otherwise.
struct ClosedMonthTests {
    private let november: Month
    private let today: Day

    init() throws {
        november = try Month(year: 2026, month: 11)
        today = try day(2026, 12, 27)
    }

    @Test("on its last day a Month is not closed")
    func openOnLastDay() throws {
        let answer = try answer([], first: day(2025, 1, 10), today: day(2026, 11, 30))

        #expect(!answer.isClosed)
    }

    @Test("a Month is closed from the day after its last one")
    func closedTheDayAfter() throws {
        let answer = try answer([], first: day(2025, 1, 10), today: day(2026, 12, 1))

        #expect(answer.isClosed)
    }

    @Test("a closed Month is compared whole against whole")
    func comparesWhole() throws {
        let movements = [try spend(148_000, on: day(2026, 10, 31)), try spend(159_000, on: day(2026, 11, 30))]
        let firstOfDecember = try day(2026, 12, 1)

        let answer = try answer(movements, first: day(2025, 1, 10), today: firstOfDecember)

        #expect(answer.spend.cents == 159_000)
        #expect(try answer.sentence == .compared(.more(Amount(cents: 11_000))))
    }

    @Test("a ledger that began in the Month before is compared")
    func comparesFromMonthBefore() throws {
        let answer = try answer([], first: day(2026, 10, 31), today: today)

        #expect(answer.sentence == .compared(.same))
    }

    @Test("a ledger that began in the closed Month itself has no sentence")
    func youngerLedgerHasNoSentence() throws {
        let answer = try answer([], first: day(2026, 11, 1), today: today)

        #expect(answer.sentence == .noSentence)
    }

    private func answer(_ movements: [Movement], first: Day, today: Day) throws -> MonthAnswer {
        let ledger = LedgerSpan(first: first, last: today)
        return MonthAnswer(of: november, movements: movements, ledger: ledger, limit: nil, today: today)
    }
}
