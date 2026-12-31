import CoreDomain
import Testing

/// The last six Months, with their limits.
struct LastMonthsTests {
    @Test("six Months ending in the one shown, oldest first, with what was spent in each")
    func listsSixMonths() throws {
        var stored = ReportFixture()
        for (month, cents) in [(7, 164_000), (8, 152_000), (9, 171_000), (10, 148_000), (11, 159_000)] {
            try stored.spend(Int64(cents), "2026-\(month)-10")
        }
        try stored.spend(115_750, "2026-12-10")
        try stored.spend(100, "2026-06-10")

        let months = try #require(try stored.report().lastMonths).months

        #expect(months.map(\.month.number) == [7, 8, 9, 10, 11, 12])
        #expect(months.map(\.spend.cents) == [164_000, 152_000, 171_000, 148_000, 159_000, 115_750])
    }

    @Test("they cross into the year before")
    func crossesTheYear() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-08-01")
        try stored.spend(100, "2026-10-01")

        let months = try #require(try stored.report(2027, 2, today: "2027-02-10").lastMonths).months

        #expect(months.map(\.month.number) == [9, 10, 11, 12, 1, 2])
    }

    @Test("Months before the first Movement, an Income too, are left out")
    func startsAtTheFirstMovement() throws {
        var stored = ReportFixture()
        try stored.income(100, "2026-10-05")
        try stored.spend(100, "2026-12-05")

        let months = try #require(try stored.report().lastMonths).months

        #expect(months.map(\.month.number) == [10, 11, 12])
        #expect(months.map(\.spend.cents) == [0, 0, 100])
    }

    @Test("with a ledger that began this Month there are no last Months")
    func needsTwoMonths() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-05")

        #expect(try stored.report().lastMonths == nil)
    }

    @Test("with nothing spent in any of them there are no last Months")
    func needsSomethingSpent() throws {
        var stored = ReportFixture()
        for month in 10...12 {
            try stored.income(100, "2026-\(month)-05")
        }

        #expect(try stored.report().lastMonths == nil)
    }

    @Test("a Movement older than the six Months leaves five of them at zero")
    func keepsEmptyMonthsOfAnOlderLedger() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-05-05")
        try stored.spend(200, "2026-12-05")

        let months = try #require(try stored.report().lastMonths).months

        #expect(months.map(\.month.number) == [7, 8, 9, 10, 11, 12])
        #expect(months.map(\.spend.cents) == [0, 0, 0, 0, 0, 200])
    }

    @Test(
        "under a bar, whole soles rounded with halves up",
        arguments: [
            (115_750, 1_158), (27_049, 270), (27_050, 271), (40, 0),
        ] as [(Int64, Int64)])
    func roundsToWholeSoles(cents: Int64, soles: Int64) throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-11-05")
        try stored.spend(cents, "2026-12-05")

        let months = try #require(try stored.report().lastMonths).months

        #expect(months.last?.wholeSoles == soles)
    }

    @Test("each Month has the limit it had, and a different one names the Month shown")
    func givesEachMonthItsLimit() throws {
        var stored = try spendingSinceJuly()
        try stored.limit(150_000, from: 2026, 9)
        try stored.limit(180_000, from: 2026, 12)

        let lastMonths = try #require(try stored.report().lastMonths)

        #expect(
            lastMonths.months.map(\.limit?.cents) == [nil, nil, 150_000, 150_000, 150_000, 180_000])
        #expect(try lastMonths.limitCaption == .shownMonth(Amount(cents: 180_000)))
    }

    @Test("with the same limit in every Month that has one, the Month is not named")
    func namesOneLimit() throws {
        var stored = try spendingSinceJuly()
        try stored.limit(150_000, from: 2026, 9)
        try stored.limit(180_000, from: 2026, 12)

        let november = try #require(try stored.report(2026, 11).lastMonths)

        #expect(try november.limitCaption == .everyMonth(Amount(cents: 150_000)))
    }

    @Test("a limit set for the first time in the Month shown is the only one")
    func namesTheFirstLimit() throws {
        var stored = try spendingSinceJuly()
        try stored.limit(180_000, from: 2026, 12)

        let lastMonths = try #require(try stored.report().lastMonths)

        #expect(try lastMonths.limitCaption == .everyMonth(Amount(cents: 180_000)))
    }

    @Test("a limit removed in the Month shown leaves only the line in the others")
    func saysOnlyPoints() throws {
        var stored = try spendingSinceJuly()
        try stored.limit(150_000, from: 2026, 9)
        try stored.limit(nil, from: 2026, 12)

        let lastMonths = try #require(try stored.report().lastMonths)

        #expect(lastMonths.limitCaption == .pointsOnly)
    }

    @Test("with no limit in any Month there is no caption")
    func saysNothingWithoutLimits() throws {
        let stored = try spendingSinceJuly()

        #expect(try #require(try stored.report().lastMonths).limitCaption == nil)
    }

    private func spendingSinceJuly() throws -> ReportFixture {
        var stored = ReportFixture()
        try stored.spend(100, "2026-07-05")
        return stored
    }
}
