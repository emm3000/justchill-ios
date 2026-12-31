import CoreDomain
import CoreTesting
import Testing

@testable import FeatureReport

/// Choosing the Month that Resumen shows.
@Suite(.timeLimit(.minutes(1)))
struct MonthReportChoiceTests {
    private let fixture: ReportFixture
    private let reports: InMemoryMonthReportRepository

    init() throws {
        fixture = try ReportFixture()
        reports = fixture.makeRepository(
            [
                try ReportExample.movement(148_000, on: "2026-10-10"),
                try ReportExample.movement(159_000, on: "2026-11-10"),
                try ReportExample.movement(1_800, on: "2026-12-10"),
            ])
    }

    @Test("the Month on screen stays, title and figures, until the chosen one is read")
    func keepsMonthWhileReading() async {
        let model = await makeReadModel()

        model.show(fixture.november)

        #expect(model.month == fixture.december)
        #expect(model.report?.spend.cents == 1_800)
    }

    @Test("the title and the figures of the chosen Month come together")
    func showsChosenMonth() async {
        let model = await makeReadModel()
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        model.show(fixture.november)
        await model.wait { $0.month == fixture.november }

        #expect(model.report?.month == fixture.november)
        #expect(model.report?.spend.cents == 159_000)
    }

    @Test("a chosen Month that cannot be read takes the place of the one on screen")
    func showsFailureOfChosenMonth() async {
        let model = await makeReadModel()
        reports.failNextReads(with: .storageFailure)

        model.show(fixture.november)
        await model.observe()

        #expect(model.phase == .failed(fixture.november))
        #expect(model.month == fixture.november)
        #expect(model.report == nil)
    }

    @Test("chosen while loading, the title changes at once")
    func changesTitleWhileLoading() {
        let model = fixture.makeModel(reports: reports)

        model.show(fixture.november)

        #expect(model.phase == .loading(fixture.november))
    }

    @Test("chosen after a failure, the title changes at once and the page is loading")
    func changesTitleAfterFailure() async {
        reports.failNextReads(with: .storageFailure)
        let model = fixture.makeModel(reports: reports)
        await model.observe()

        model.show(fixture.november)

        #expect(model.phase == .loading(fixture.november))
    }

    @Test("of two Months chosen quickly the last one wins, also when the first answers later")
    func showsLastOfTwo() async {
        let slowReports = fixture.makeRepository(
            [try? ReportExample.movement(159_000, on: "2026-11-10")].compactMap(\.self), withholdsReads: true)
        let model = fixture.makeModel(reports: slowReports)
        model.show(fixture.november)
        let readingNovember = Task.immediate { await model.observe() }
        model.show(fixture.october)
        let readingOctober = Task.immediate { await model.observe() }
        defer { readingOctober.cancel() }

        slowReports.answerReads()
        await readingNovember.value
        await model.wait { $0.isLoaded }

        #expect(model.month == fixture.october)
    }

    @Test("the late failure of a Month that is no longer wanted is not shown")
    func ignoresLateFailure() async {
        let model = await makeReadModel()
        model.show(fixture.november)
        let readingNovember = Task.immediate { await model.observe() }
        model.show(fixture.october)

        reports.failReads(with: .storageFailure)
        await readingNovember.value

        #expect(model.month == fixture.december)
        #expect(!model.isOutdated)
    }

    @Test("going to another Month and back at once reads again")
    func readsAgainAfterGoingAndComingBack() async {
        let model = await makeReadModel()
        let request = model.readRequest

        model.show(fixture.november)
        model.show(fixture.december)

        #expect(model.readRequest != request)
    }

    @Test("choosing the Month that is already shown reads nothing")
    func keepsSameMonth() async {
        let model = await makeReadModel()
        let request = model.readRequest

        model.show(fixture.december)

        #expect(model.readRequest == request)
    }

    @Test("the Months from the first Movement to the current one are offered, as in Inicio")
    func offersMonths() async {
        let model = await makeReadModel()

        #expect(model.monthsOffered == [fixture.october, fixture.november, fixture.december])
    }

    @Test("with nothing noted ever only the current Month is offered")
    func offersCurrentMonthWithNothingNoted() async {
        let model = fixture.makeModel(reports: fixture.makeRepository([]))
        model.show(fixture.november)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.isLoaded }

        #expect(model.monthsOffered == [fixture.december])
    }

    @Test("when the first Movement cannot be read, the Months from the one on screen are offered")
    func offersMonthsWithNoFirstMovement() async {
        reports.failNextReads(with: .storageFailure)
        let model = fixture.makeModel(reports: reports)
        model.show(fixture.november)
        await model.observe()

        #expect(model.monthsOffered == [fixture.november, fixture.december])
    }

    /// Showing December. Nobody is reading when it returns.
    private func makeReadModel() async -> MonthReportModel {
        let model = fixture.makeModel(reports: reports)
        let reading = Task { await model.observe() }
        await model.wait { $0.isLoaded }
        reading.cancel()
        await reading.value
        return model
    }
}
