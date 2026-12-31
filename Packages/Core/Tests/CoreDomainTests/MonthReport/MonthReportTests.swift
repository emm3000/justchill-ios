import CoreDomain
import Testing

/// The answer, Entró and Salió and the closing sentence.
struct MonthReportTests {
    @Test("the Month of the example answers what was spent and how much less than a month ago")
    func answersTheMonth() throws {
        var stored = ReportFixture()
        try stored.spend(130_000, "2026-11-27")
        try stored.spend(29_000, "2026-11-28")
        try stored.spend(115_750, "2026-12-01")

        let report = try stored.report()

        #expect(report.isCurrent)
        #expect(report.spend.cents == 115_750)
        #expect(try report.comparison == .less(Amount(cents: 14_250)))
    }

    @Test("a Spend dated after today counts in the figure and not in the comparison")
    func keepsLaterDaysOutOfTheComparison() throws {
        var stored = ReportFixture()
        try stored.spend(1_800, "2026-11-01")
        try stored.spend(1_800, "2026-12-27")
        try stored.spend(900, "2026-12-28")

        let report = try stored.report()

        #expect(report.spend.cents == 2_700)
        #expect(report.comparison == .same)
    }

    @Test("a ledger younger than a month has no comparison")
    func hasNoComparisonWhenYoung() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-11-28")
        try stored.spend(100, "2026-12-27")

        #expect(try stored.report().comparison == nil)
    }

    @Test("a closed Month is compared whole and says what was kept of every hundred")
    func answersAClosedMonth() throws {
        var stored = ReportFixture()
        try stored.spend(148_000, "2026-10-15")
        try stored.spend(159_000, "2026-11-30")
        try stored.income(320_000, "2026-11-01")

        let report = try stored.report(2026, 11)

        #expect(!report.isCurrent)
        #expect(report.spend.cents == 159_000)
        #expect(try report.comparison == .more(Amount(cents: 11_000)))
        #expect(report.income?.total.cents == 320_000)
        #expect(report.closing == .ofEveryHundred(spent: 50, kept: 50))
    }

    @Test(
        "of every hundred that came in, what was spent is rounded and never 0 nor 100",
        arguments: [
            (319_999, 99, 1), (1, 1, 99), (0, 0, 100),
        ] as [(Int64, Int, Int)])
    func saysOfEveryHundred(cents: Int64, spent: Int, kept: Int) throws {
        #expect(try closing(income: 320_000, spend: cents) == .ofEveryHundred(spent: spent, kept: kept))
    }

    @Test("an exact half of the hundred goes up")
    func roundsHalfUp() throws {
        #expect(try closing(income: 20_000, spend: 300) == .ofEveryHundred(spent: 2, kept: 98))
    }

    @Test("spending what came in is said so")
    func saysSpentAll() throws {
        #expect(try closing(income: 320_000, spend: 320_000) == .spentAll)
    }

    @Test("spending more than what came in says by how much")
    func saysSpentMore() throws {
        #expect(try closing(income: 320_000, spend: 320_001) == .spentMore(Amount(cents: 1)))
    }

    @Test("a closed Month with no Income has no closing sentence")
    func closesNothingWithoutIncome() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-11-30")

        #expect(try stored.report(2026, 11).closing == nil)
    }

    @Test("the current Month with only an Income spends zero, with no sentence, Categories nor Accounts")
    func answersOnlyIncomes() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-10-01")
        try stored.income(320_000, "2026-12-01")

        let report = try stored.report()

        #expect(!report.isEmpty)
        #expect(report.spend == .zero)
        #expect(report.comparison == .same)
        #expect(report.income?.total.cents == 320_000)
        #expect(report.closing == nil)
        #expect(report.categories.isEmpty)
        #expect(report.accounts.isEmpty)
    }

    @Test("with nothing ever noted there is no report")
    func hasNoReportWithNothingNoted() throws {
        let stored = ReportFixture()

        #expect(try MonthReport(stored.ledger(2026, 12), today: stored.day("2026-12-27")) == nil)
    }

    @Test("a Month with nothing noted still answers, with its comparison")
    func answersAnEmptyMonth() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-11-01")

        let report = try stored.report()

        #expect(report.isEmpty)
        #expect(report.spend == .zero)
        #expect(try report.comparison == .less(Amount(cents: 100)))
    }

    @Test("at midnight the Month on screen becomes a closed one, compared with the whole Month before")
    func closesAtMidnight() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-11-30")
        try stored.spend(300, "2026-12-31")
        try stored.income(1_000, "2026-12-01")

        let report = try stored.report(today: "2027-01-01")

        #expect(!report.isCurrent)
        #expect(try report.comparison == .more(Amount(cents: 200)))
        #expect(report.closing == .ofEveryHundred(spent: 30, kept: 70))
    }

    @Test("a Month after the current one has no comparison and no closing sentence")
    func saysNothingOfALaterMonth() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-10-01")
        try stored.spend(100, "2026-12-27")
        try stored.income(1_000, "2026-12-27")

        let report = try stored.report(today: "2026-11-15")

        #expect(!report.isCurrent)
        #expect(report.comparison == nil)
        #expect(report.closing == nil)
    }

    private func closing(income: Int64, spend: Int64) throws -> ClosingSentence? {
        var stored = ReportFixture()
        try stored.income(income, "2026-11-01")
        if spend > 0 {
            try stored.spend(spend, "2026-11-02")
        }
        return try stored.report(2026, 11).closing
    }
}
