import CoreDomain
import Testing

/// "The month line" of `docs/product/home.md`. Today is 27 December 2026 and the ledger is old, unless a test says
/// otherwise.
struct MonthLineTests {
    private let today: Day
    private let old: Day

    init() throws {
        today = try day(2026, 12, 27)
        old = try day(2025, 1, 10)
    }

    @Test("it rises on each day by its Spends, stays level without them, and leaves an Income out")
    func rises() throws {
        let line = try line(
            [
                spend(1_000, on: day(2026, 12, 2)), spend(500, on: day(2026, 12, 2)),
                income(9_000, on: day(2026, 12, 3)),
                spend(200, on: day(2026, 12, 4)),
            ],
            today: day(2026, 12, 5))

        #expect(line.runningSpend.map(\.cents) == [0, 1_500, 1_500, 1_700, 1_700])
    }

    @Test("a Movement dated after today is not in the line")
    func leavesOutFuture() throws {
        let line = try line([spend(1_800, on: today), spend(900, on: day(2026, 12, 28))])

        #expect(line.runningSpend.count == 27)
        #expect(line.spentWhereItEnds.cents == 1_800)
    }

    @Test("a closed Month goes to its last day")
    func endsOnTheLastDay() throws {
        let november = try Month(year: 2026, month: 11)

        let line = try line([spend(100, on: day(2026, 11, 30))], month: november)

        #expect(line.isClosed)
        #expect(line.runningSpend.count == 30)
        #expect(line.spentWhereItEnds.cents == 100)
    }

    @Test("on day 1 the line has one day")
    func startsOnDayOne() throws {
        #expect(try line([], today: day(2026, 12, 1)).runningSpend == [.zero])
    }

    @Test("a Month still to come, which only a clock moved back shows, has no days")
    func hasNoDaysYet() throws {
        #expect(try line([], month: Month(year: 2027, month: 1)).runningSpend.isEmpty)
    }

    @Test("with nothing noted ever there is no line")
    func needsAMovement() throws {
        let ledger = MonthLedger(
            month: today.month, listed: [], movementsOfMonthBefore: [], span: nil, limitChanges: [])

        #expect(ledger.line(on: today) == nil)
    }

    @Test("with a limit, that is the reference, in the current Month and in a closed one", arguments: [11, 12])
    func refersToTheLimit(month: Int) throws {
        let line = try line(
            [spend(100, on: day(2026, 11, 1)), spend(100, on: day(2026, 10, 1))],
            month: Month(year: 2026, month: month), limitCents: 180_000)

        #expect(line.reference == .limit(try Amount(cents: 180_000)))
    }

    @Test("with no limit and a sentence that compares, the reference is the Month before, whole")
    func refersToTheMonthBefore() throws {
        let line = try line([
            spend(130_000, on: day(2026, 11, 27)), spend(29_000, on: day(2026, 11, 28)),
            spend(115_750, on: day(2026, 12, 1)),
        ])

        let november = try monthBefore(of: line)
        #expect(november.count == 30)
        #expect(november[26].cents == 130_000)
        #expect(november.last?.cents == 159_000)
        #expect(line.top.cents == 159_000)
    }

    @Test("with no limit and no comparison there is no reference")
    func hasNoReference() throws {
        let line = try line(
            [spend(100, on: day(2026, 11, 28)), spend(100, on: today)], first: day(2026, 11, 28))

        #expect(line.reference == nil)
    }

    @Test("a longer Month before loses its extra days beside the current Month")
    func cutsTheMonthBefore() throws {
        let line = try line(january, today: day(2027, 2, 3))

        let before = try monthBefore(of: line)
        #expect(before.count == 28)
        #expect(before.last?.cents == 1_000)
    }

    @Test("a longer Month before carries its whole figure in its last point beside a closed Month")
    func carriesTheWholeMonthBefore() throws {
        let line = try line(january, month: Month(year: 2027, month: 2), today: day(2027, 3, 1))

        let before = try monthBefore(of: line)
        #expect(before.count == 28)
        #expect(before[26].cents == 0)
        #expect(before.last?.cents == 10_000)
    }

    @Test("a Month before that spent nothing on the days drawn is not a reference, though the sentence compares")
    func skipsAnEmptyMonthBefore() throws {
        let ledger = try ledger(
            [spend(9_000, on: day(2027, 1, 31))], month: Month(year: 2027, month: 2), first: old, limitCents: nil)
        let lastOfJanuary = try day(2027, 2, 27)

        #expect(ledger.line(on: lastOfJanuary)?.reference == nil)
        #expect(ledger.answer(on: lastOfJanuary)?.comparison == .same)
    }

    @Test("the top is the limit while the line is not over it", arguments: [115_750, 180_000] as [Int64])
    func topsAtTheLimit(spent: Int64) throws {
        let line = try line([spend(spent, on: day(2026, 12, 1))], limitCents: 180_000)

        #expect(line.top.cents == 180_000)
        #expect(!line.needsAttention)
    }

    @Test("over the limit the top is the line")
    func topsAtTheLine() throws {
        let line = try line([spend(188_640, on: day(2026, 12, 1))], limitCents: 180_000)

        #expect(line.top.cents == 188_640)
        #expect(line.needsAttention)
    }

    @Test("a Movement dated after today takes the Month over its limit, but not the line")
    func goesOverAfterToday() throws {
        let line = try line(
            [spend(10_000, on: day(2026, 12, 1)), spend(30_000, on: day(2026, 12, 28))], limitCents: 10_000)

        #expect(line.needsAttention)
        #expect(line.spentWhereItEnds.cents == 10_000)
        #expect(line.top.cents == 10_000)
    }

    @Test("a closed Month over its limit asks for no attention")
    func asksForNoAttentionWhenClosed() throws {
        let line = try line(
            [spend(20_000, on: day(2026, 11, 1))], month: Month(year: 2026, month: 11), limitCents: 10_000)

        #expect(line.isClosed)
        #expect(!line.needsAttention)
    }

    @Test("on the first day the dot leaves as much room above as below")
    func leavesRoomOnTheFirstDay() throws {
        let line = try line([spend(1_200, on: today)], first: today)

        #expect(line.isFirstDay)
        #expect(line.reference == nil)
        #expect(line.top.cents == 2_400)
    }

    @Test("on the first day a limit above the dot is the top")
    func topsAtTheLimitOnTheFirstDay() throws {
        let line = try line([spend(1_200, on: today)], first: today, limitCents: 180_000)

        #expect(line.isFirstDay)
        #expect(line.top.cents == 180_000)
    }

    @Test("the day after the first there is a line")
    func hasALineAfterTheFirstDay() throws {
        #expect(try !line([spend(1_200, on: today)], today: day(2026, 12, 28), first: today).isFirstDay)
    }

    /// 10.00 on the 28th and 90.00 on the 29th.
    private var january: [Movement] {
        get throws { [try spend(1_000, on: day(2027, 1, 28)), try spend(9_000, on: day(2027, 1, 29))] }
    }

    private func monthBefore(of line: MonthLine) throws -> [Amount] {
        guard case .monthBefore(let runningSpend) = line.reference else {
            Issue.record("the reference is not the Month before")
            return []
        }
        return runningSpend
    }

    private func line(
        _ movements: [Movement], month: Month? = nil, today: Day? = nil, first: Day? = nil, limitCents: Int64? = nil
    ) throws -> MonthLine {
        let today = today ?? self.today
        let ledger = try ledger(movements, month: month ?? today.month, first: first ?? old, limitCents: limitCents)
        return try #require(ledger.line(on: today))
    }

    private func ledger(_ movements: [Movement], month: Month, first: Day, limitCents: Int64?) throws -> MonthLedger {
        let limit = try limitCents.map { MonthlyLimitChange(month: first.month, amount: try Amount(cents: $0)) }
        return MonthLedger(
            month: month,
            listed: movements.filter { $0.occurredAt.month == month }.map {
                ListedMovement(
                    movement: $0, category: nil, account: Account(id: $0.accountID, name: "Efectivo", type: .cash))
            },
            movementsOfMonthBefore: movements.filter { $0.occurredAt.month == month.previous },
            span: LedgerSpan(first: first, last: movements.map { Day($0.occurredAt) }.max() ?? first),
            limitChanges: limit.map { [$0] } ?? []
        )
    }
}
