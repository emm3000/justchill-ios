import CoreDomain
import Testing

/// Today is 27 December 2026 and the ledger is old, unless a test says otherwise.
struct CurrentMonthSentenceTests {
    private let today: Day
    private let ledger: LedgerSpan

    init() throws {
        today = try day(2026, 12, 27)
        ledger = LedgerSpan(first: try day(2025, 1, 10), last: today)
    }

    @Test("a Month before counts up to the same day")
    func comparesUpToSameDay() throws {
        let movements = [
            try spend(130_000, on: day(2026, 11, 27)),
            try spend(29_000, on: day(2026, 11, 28)),
            try spend(115_750, on: day(2026, 12, 27)),
        ]

        let answer = try answer(movements)

        #expect(try answer.sentence == .compared(.less(Amount(cents: 14_250))))
    }

    @Test("one cent over is more")
    func oneCentIsMore() throws {
        let movements = [try spend(1_000, on: day(2026, 11, 1)), try spend(1_001, on: day(2026, 12, 1))]

        let answer = try answer(movements)

        #expect(try answer.sentence == .compared(.more(Amount(cents: 1))))
    }

    @Test("equal Spends are the same")
    func equalIsSame() throws {
        let movements = [try spend(1_000, on: day(2026, 11, 1)), try spend(1_000, on: day(2026, 12, 1))]

        let answer = try answer(movements)

        #expect(answer.sentence == .compared(.same))
    }

    @Test("a ledger that began on the same day of the Month before is compared")
    func comparesFromSameDay() throws {
        let ledger = LedgerSpan(first: try day(2026, 11, 27), last: today)

        let answer = MonthAnswer(of: today.month, movements: [], ledger: ledger, limit: nil, today: today)

        #expect(answer.sentence == .compared(.same))
    }

    @Test("a ledger that began one day later counts so far this Month")
    func youngerLedgerCountsSoFar() throws {
        let ledger = LedgerSpan(first: try day(2026, 11, 28), last: today)

        let answer = MonthAnswer(of: today.month, movements: [], ledger: ledger, limit: nil, today: today)

        #expect(answer.sentence == .soFar)
    }

    @Test("the last day of a shorter Month stands for the 31st")
    func lastDayOfShorterMonth() throws {
        let today = try day(2026, 12, 31)
        let ledger = LedgerSpan(first: try day(2026, 11, 30), last: today)
        let movements = [try spend(500, on: day(2026, 11, 30))]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: nil, today: today)

        #expect(try answer.sentence == .compared(.less(Amount(cents: 500))))
    }

    @Test("with every Movement dated today, it counts since today")
    func countsSinceToday() throws {
        let ledger = LedgerSpan(first: today, last: today)

        let answer = MonthAnswer(of: today.month, movements: [], ledger: ledger, limit: nil, today: today)

        #expect(answer.sentence == .countingSince(today))
    }

    @Test("the day after those Movements counts so far this Month")
    func nextDayCountsSoFar() throws {
        let ledger = LedgerSpan(first: today, last: today)
        let nextDay = try day(2026, 12, 28)

        let answer = MonthAnswer(of: today.month, movements: [], ledger: ledger, limit: nil, today: nextDay)

        #expect(answer.sentence == .soFar)
    }

    @Test("a ledger whose only Movement is dated after today counts so far this Month")
    func onlyFutureCountsSoFar() throws {
        let tomorrow = try day(2026, 12, 28)
        let ledger = LedgerSpan(first: tomorrow, last: tomorrow)

        let answer = MonthAnswer(of: today.month, movements: [], ledger: ledger, limit: nil, today: today)

        #expect(answer.sentence == .soFar)
    }

    @Test("a Movement dated after today stays out of the comparison")
    func leavesOutFuture() throws {
        let movements = [
            try spend(1_800, on: day(2026, 11, 27)),
            try spend(1_800, on: day(2026, 12, 27)),
            try spend(900, on: day(2026, 12, 28)),
        ]

        let answer = try answer(movements)

        #expect(answer.sentence == .compared(.same))
    }

    @Test("an Income stays out of the comparison")
    func leavesOutIncome() throws {
        let ledger = LedgerSpan(first: try day(2026, 11, 27), last: today)
        let movements = [try income(5_000, on: day(2026, 11, 27))]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: nil, today: today)

        #expect(answer.sentence == .compared(.same))
    }

    @Test("on 3 February it is 1 to 3 February against 1 to 3 January")
    func comparesFirstDays() throws {
        let today = try day(2027, 2, 3)
        let movements = [
            try spend(1_000, on: day(2027, 1, 3)),
            try spend(7_000, on: day(2027, 1, 4)),
            try spend(1_000, on: day(2027, 2, 1)),
        ]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: nil, today: today)

        #expect(answer.sentence == .compared(.same))
    }

    @Test("on 1 January the Month before is December of the year before")
    func comparesAcrossYears() throws {
        let today = try day(2027, 1, 1)
        let movements = [try spend(2_400, on: day(2026, 12, 1))]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: nil, today: today)

        #expect(try answer.sentence == .compared(.less(Amount(cents: 2_400))))
    }

    private func answer(_ movements: [Movement]) throws -> MonthAnswer {
        MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: nil, today: today)
    }
}
