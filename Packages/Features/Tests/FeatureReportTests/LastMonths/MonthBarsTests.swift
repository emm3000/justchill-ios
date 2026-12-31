import CoreDomain
import CoreTesting
import Testing

@testable import FeatureReport

/// How tall the bars and the dotted lines are.
struct MonthBarsTests {
    private let fixture: ReportFixture

    init() throws {
        fixture = try ReportFixture()
    }

    @Test("the tallest bar takes the whole height, and nothing spent has no bar")
    func measuresBars() throws {
        let bars = try makeBars([
            try ReportExample.movement(20_000, on: "2026-10-10"), try ReportExample.movement(10_000, on: "2026-12-10"),
        ])

        #expect(bars.heights == [1, 0, 0.5])
        #expect(bars.limitLines.isEmpty)
    }

    @Test("a limit above every bar takes the whole height")
    func measuresAgainstLimit() throws {
        let limit = MonthlyLimitChange(month: fixture.december, amount: try Amount(cents: 40_000))
        let bars = try makeBars(
            [
                try ReportExample.movement(20_000, on: "2026-11-10"),
                try ReportExample.movement(10_000, on: "2026-12-10"),
            ],
            limitChanges: [limit])

        #expect(bars.heights == [0.5, 0.25])
        #expect(bars.limitLines == [MonthBars.LimitLine(places: 1...1, height: 1)])
    }

    @Test("neighbouring Months with the same limit share one line")
    func joinsEqualLimits() throws {
        let bars = try makeBars(try ReportExample.movements(), limitChanges: try ReportExample.limitChanges())

        #expect(bars.limitLines.map(\.places) == [2...4, 5...5])
        #expect(bars.limitLines.last?.height == 1)
    }

    @Test("the same limit on both sides of a Month with none is two lines")
    func splitsLimitAroundGap() throws {
        let limit = try Amount(cents: 100)
        let bars = try makeBars(
            [try ReportExample.movement(100, on: "2026-10-10")],
            limitChanges: [
                MonthlyLimitChange(month: fixture.october, amount: limit),
                MonthlyLimitChange(month: fixture.november, amount: nil),
                MonthlyLimitChange(month: fixture.december, amount: limit),
            ])

        #expect(bars.limitLines.map(\.places) == [0...0, 2...2])
    }

    @Test(
        "a bar is measured against the longest one, and anything above zero can be seen",
        arguments: [(0, 0), (1, 0.03), (50_000, 0.5), (100_000, 1)] as [(Int64, Double)])
    func measuresLength(cents: Int64, expected: Double) throws {
        #expect(try Amount(cents: cents).barLength(outOf: Amount(cents: 100_000)) == expected)
    }

    @Test("with nothing to measure against there is no bar")
    func hasNoBarWithNothing() {
        #expect(Amount.zero.barLength(outOf: .zero) == 0)
    }

    private func makeBars(_ movements: [Movement], limitChanges: [MonthlyLimitChange] = []) throws -> MonthBars {
        let report = try fixture.report(movements, limitChanges: limitChanges)
        return MonthBars(try #require(report.lastMonths).months)
    }
}
