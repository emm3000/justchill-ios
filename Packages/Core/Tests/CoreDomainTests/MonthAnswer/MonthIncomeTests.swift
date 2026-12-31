import CoreDomain
import Testing

struct MonthIncomeTests {
    private let today: Day

    init() throws {
        today = try day(2026, 12, 27)
    }

    @Test("an Income never changes the figure")
    func incomeLeavesFigure() throws {
        let answer = try answer([spend(1_800, on: today), income(320_000, on: today)])

        #expect(answer.spend.cents == 1_800)
    }

    @Test("a Month with no Income has no Income to show")
    func noIncome() throws {
        let answer = try answer([spend(1_800, on: today)])

        #expect(answer.income == nil)
    }

    @Test("Entró adds the Month's Incomes")
    func addsIncomes() throws {
        let answer = try answer([income(300_000, on: today), income(20_000, on: today)])

        #expect(try answer.income?.total == Amount(cents: 320_000))
    }

    @Test("an Income above the Spend leaves a positive Net")
    func positiveNet() throws {
        let answer = try answer([income(320_000, on: today), spend(115_750, on: today)])

        #expect(try answer.income?.net == .positive(Amount(cents: 204_250)))
    }

    @Test("an Income equal to the Spend leaves a Net of zero")
    func zeroNet() throws {
        let answer = try answer([income(5_000, on: today), spend(5_000, on: today)])

        #expect(answer.income?.net == .zero)
    }

    @Test("an Income below the Spend leaves a negative Net")
    func negativeNet() throws {
        let answer = try answer([income(5_000, on: today), spend(100_000, on: today)])

        #expect(try answer.income?.net == .negative(Amount(cents: 95_000)))
    }

    @Test("the Net takes the whole Month, days after today too")
    func netTakesWholeMonth() throws {
        let tomorrow = try day(2026, 12, 28)

        let answer = try answer([income(5_000, on: tomorrow), spend(1_000, on: tomorrow)])

        #expect(try answer.income?.net == .positive(Amount(cents: 4_000)))
    }

    @Test("a closed Month has its own Income and Net")
    func closedMonthNet() throws {
        let november = try Month(year: 2026, month: 11)
        let movements = [
            try spend(159_000, on: day(2026, 11, 30)),
            try income(320_000, on: day(2026, 11, 1)),
            try income(999, on: today),
        ]

        let answer = MonthAnswer(of: november, movements: movements, ledger: try ledger(), limit: nil, today: today)

        #expect(try answer.income?.net == .positive(Amount(cents: 161_000)))
    }

    private func answer(_ movements: [Movement]) throws -> MonthAnswer {
        MonthAnswer(of: today.month, movements: movements, ledger: try ledger(), limit: nil, today: today)
    }

    private func ledger() throws -> LedgerSpan {
        LedgerSpan(first: try day(2025, 1, 10), last: today)
    }
}
