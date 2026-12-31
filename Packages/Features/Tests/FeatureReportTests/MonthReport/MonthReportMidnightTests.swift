import CoreDomain
import CoreTesting
import Testing

@testable import FeatureReport

@Suite(.timeLimit(.minutes(1)))
struct MonthReportMidnightTests {
    private let fixture: ReportFixture
    /// 31 Dec 2026, 23:59 in Lima. In UTC it is already January.
    private let clock: MovableClock
    private let reports: InMemoryMonthReportRepository

    init() throws {
        fixture = try ReportFixture()
        clock = try MovableClock("2027-01-01T04:59:00Z")
        reports = fixture.makeRepository(try ReportExample.movements())
    }

    @Test(
        "the current Month becomes a closed one where it is, with no new read",
        arguments: DayChange.allCases, [false, true])
    func closesMonthOnScreen(change: DayChange, isOutdated: Bool) async throws {
        let model = fixture.makeModel(reports: reports, clock: clock)
        let reading = Task { await model.observe() }
        await model.wait { $0.isLoaded }
        #expect(model.report?.isCurrent == true)
        if isOutdated {
            reports.failReads(with: .storageFailure)
            await reading.value
        }

        try clock.move(to: "2027-01-01T05:00:00Z")
        switch change {
        case .midnight: model.dayChanged()
        case .comingBack: model.comeBack()
        }
        reading.cancel()

        #expect(model.month == fixture.december)
        #expect(model.report?.isCurrent == false)
        #expect(model.report?.comparison == .less(try Amount(cents: 43_250)))
        #expect(model.report?.closing == .ofEveryHundred(spent: 36, kept: 64))
        #expect(model.isOutdated == isOutdated)
    }

    @Test("the new Month is offered once it starts")
    func offersNewMonth() async throws {
        let model = fixture.makeModel(reports: reports, clock: clock)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.isLoaded }

        try clock.move(to: "2027-01-01T05:00:00Z")
        model.dayChanged()

        #expect(model.monthsOffered.last == (try Month(year: 2027, month: 1)))
    }
}
