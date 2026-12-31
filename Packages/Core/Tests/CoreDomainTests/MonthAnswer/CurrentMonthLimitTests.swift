import CoreDomain
import Testing

/// The rows "Current, with a limit" of `docs/product/home.md` and their worked examples.
/// Today is 27 December 2026, the ledger is old and the limit is S/ 1,800, unless a test says otherwise.
struct CurrentMonthLimitTests {
    private let today: Day
    private let ledger: LedgerSpan
    private let limit: Amount

    init() throws {
        today = try day(2026, 12, 27)
        ledger = LedgerSpan(first: try day(2025, 1, 10), last: today)
        limit = try Amount(cents: 180_000)
    }

    @Test("what is left is the limit minus the Spends, shared among the days left with today")
    func sharesWhatIsLeft() throws {
        let answer = try answer(spent: 115_750)

        #expect(answer.leftToSpend == .left(try Amount(cents: 64_250)))
        #expect(answer.sentence == .eachDay(try Amount(cents: 12_850)))
    }

    @Test("the fraction of a cent is dropped")
    func dropsTheFraction() throws {
        let firstOfJanuary = try day(2027, 1, 1)

        #expect(try answer(spent: 0, today: firstOfJanuary).sentence == .eachDay(Amount(cents: 5_806)))
    }

    @Test("a shorter Month has fewer days left")
    func countsTheDaysOfFebruary() throws {
        let tenthOfFebruary = try day(2027, 2, 10)

        #expect(try answer(spent: 80_000, today: tenthOfFebruary).sentence == .eachDay(Amount(cents: 5_263)))
    }

    @Test("on the day before the last there are two days left")
    func countsTwoDays() throws {
        #expect(try answer(spent: 170_000, today: day(2026, 12, 30)).sentence == .eachDay(Amount(cents: 5_000)))
    }

    @Test("on the last day what is left is for today", arguments: [170_000, 179_999] as [Int64])
    func isForToday(spent: Int64) throws {
        #expect(try answer(spent: spent, today: day(2026, 12, 31)).sentence == .lastDay)
    }

    @Test("at exactly the limit nothing is left and it is not over", arguments: [27, 31])
    func isNotOverAtTheLimit(dayNumber: Int) throws {
        let answer = try answer(spent: 180_000, today: day(2026, 12, dayNumber))

        #expect(answer.leftToSpend == .left(.zero))
        #expect(answer.sentence == .spentOfLimit(limit))
    }

    @Test("less than a cent for each day is not said")
    func hidesLessThanACent() throws {
        #expect(try answer(spent: 179_996).sentence == .spentOfLimit(limit))
    }

    @Test("one cent for each day is said")
    func saysOneCent() throws {
        #expect(try answer(spent: 179_995).sentence == .eachDay(Amount(cents: 1)))
    }

    @Test("one cent above the limit is over it")
    func isOverFromOneCent() throws {
        let answer = try answer(spent: 180_001)

        #expect(answer.leftToSpend == .over(try Amount(cents: 1)))
        #expect(answer.sentence == .spentOfLimit(limit))
    }

    @Test("a Movement dated after today counts, and can take the Month over")
    func countsFuture() throws {
        let hundred = try Amount(cents: 10_000)
        let movements = [try spend(10_000, on: day(2026, 12, 1)), try spend(30_000, on: day(2026, 12, 28))]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: hundred, today: today)

        #expect(answer.leftToSpend == .over(try Amount(cents: 30_000)))
    }

    @Test("an Income leaves what is left as it was")
    func ignoresIncome() throws {
        let movements = [try income(320_000, on: day(2026, 12, 1))]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: limit, today: today)

        #expect(answer.leftToSpend == .left(limit))
        #expect(answer.sentence == .eachDay(try Amount(cents: 36_000)))
    }

    @Test("with every Movement dated today it counts since today")
    func countsSinceToday() throws {
        #expect(try answerOfFirstDay(spent: 1_200).sentence == .countingSince(today))
    }

    @Test("over the limit on the first day, it says what was spent of it")
    func saysTheLimitOnTheFirstDay() throws {
        #expect(try answerOfFirstDay(spent: 180_100).sentence == .spentOfLimit(limit))
    }

    @Test("the cents of a limit count in what is left")
    func countsTheCentsOfTheLimit() throws {
        let withCents = try Amount(cents: 180_050)

        let answer = MonthAnswer(of: today.month, movements: [], ledger: ledger, limit: withCents, today: today)

        #expect(answer.leftToSpend == .left(withCents))
    }

    @Test("a limit of zero has nothing left with nothing spent")
    func acceptsZero() throws {
        let answer = MonthAnswer(of: today.month, movements: [], ledger: ledger, limit: .zero, today: today)

        #expect(answer.leftToSpend == .left(.zero))
        #expect(answer.sentence == .spentOfLimit(.zero))
    }

    /// Only a clock that was moved back shows such a Month. With the days of today it would divide by zero.
    @Test("a Month still to come has all its days left")
    func sharesAMonthToCome() throws {
        let february = try Month(year: 2027, month: 2)
        let limit = try Amount(cents: 2_800)

        let answer = MonthAnswer(
            of: february, movements: [], ledger: ledger, limit: limit, today: try day(2026, 12, 29))

        #expect(answer.sentence == .eachDay(try Amount(cents: 100)))
    }

    @Test("the comparison with the Month before is still there for Resumen")
    func keepsTheComparison() throws {
        #expect(try answer(spent: 100).comparison == .more(Amount(cents: 100)))
    }

    private func answer(spent: Int64, today: Day? = nil) throws -> MonthAnswer {
        let today = today ?? self.today
        let movements = [try spend(spent, on: day(today.month.year, today.month.number, 1))]
        return MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: limit, today: today)
    }

    private func answerOfFirstDay(spent: Int64) throws -> MonthAnswer {
        MonthAnswer(
            of: today.month, movements: [try spend(spent, on: today)], ledger: LedgerSpan(first: today, last: today),
            limit: limit, today: today)
    }
}
