import CoreDomain
import Testing

/// The row "Closed, with a limit" of `docs/product/home.md`: November, with S/ 1,590.00 spent.
struct ClosedMonthLimitTests {
    @Test("under its limit, a closed Month spent less")
    func isLess() throws {
        #expect(try answer(limit: 180_000).sentence == sentence(.less(Amount(cents: 21_000)), limit: 180_000))
    }

    @Test("over its limit, a closed Month spent more")
    func isMore() throws {
        #expect(try answer(limit: 150_000).sentence == sentence(.more(Amount(cents: 9_000)), limit: 150_000))
    }

    @Test("at its limit, a closed Month spent the same")
    func isSame() throws {
        #expect(try answer(limit: 159_000).sentence == sentence(.same, limit: 159_000))
    }

    @Test("the cents of a limit count in the difference")
    func countsCents() throws {
        #expect(try answer(limit: 180_050).sentence == sentence(.less(Amount(cents: 21_050)), limit: 180_050))
    }

    @Test("a closed Month never says what is left")
    func hasNothingLeft() throws {
        #expect(try answer(limit: 180_000).leftToSpend == nil)
    }

    private func answer(limit: Int64) throws -> MonthAnswer {
        let november = [try spend(130_000, on: day(2026, 11, 27)), try spend(29_000, on: day(2026, 11, 28))]
        return MonthAnswer(
            of: try Month(year: 2026, month: 11),
            movements: november + [try spend(148_000, on: day(2026, 10, 5))],
            ledger: LedgerSpan(first: try day(2025, 1, 10), last: try day(2026, 12, 27)),
            limit: try Amount(cents: limit),
            today: try day(2026, 12, 27)
        )
    }

    private func sentence(_ comparison: MonthlyComparison, limit: Int64) throws -> MonthSentence {
        .comparedToLimit(comparison, limit: try Amount(cents: limit))
    }
}
