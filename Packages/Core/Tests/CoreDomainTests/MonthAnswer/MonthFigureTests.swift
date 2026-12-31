import CoreDomain
import Testing

struct MonthFigureTests {
    private let today: Day
    private let ledger: LedgerSpan

    init() throws {
        today = try day(2026, 12, 27)
        ledger = LedgerSpan(first: try day(2025, 1, 10), last: today)
    }

    @Test("the figure adds the Month's Spends")
    func addsSpends() throws {
        let movements = [try spend(1_250, on: day(2026, 12, 1)), try spend(1_800, on: day(2026, 12, 27))]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: nil, today: today)

        #expect(answer.spend.cents == 3_050)
    }

    @Test("a Movement dated after today counts in the figure")
    func countsFuture() throws {
        let movements = [try spend(1_800, on: day(2026, 12, 27)), try spend(900, on: day(2026, 12, 28))]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: nil, today: today)

        #expect(answer.spend.cents == 2_700)
    }

    @Test("a Spend of another Month stays out of the figure")
    func leavesOutOtherMonths() throws {
        let movements = [try spend(1_800, on: day(2026, 12, 1)), try spend(900, on: day(2026, 11, 30))]

        let answer = MonthAnswer(of: today.month, movements: movements, ledger: ledger, limit: nil, today: today)

        #expect(answer.spend.cents == 1_800)
    }
}
