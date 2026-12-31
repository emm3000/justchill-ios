import CoreDomain
import CoreTesting
import Testing

@testable import FeatureReport

/// The table of states of Resumen in `docs/product/report.md`.
@Suite(.timeLimit(.minutes(1)))
struct MonthReportStatesTests {
    private let fixture: ReportFixture

    init() throws {
        fixture = try ReportFixture()
    }

    @Test("before anything is read there is the current Month, and nothing to share")
    func startsLoading() {
        let model = fixture.makeModel(reports: fixture.makeRepository([]))

        #expect(model.phase == .loading(fixture.december))
        #expect(model.month == fixture.december)
        #expect(model.report == nil)
    }

    @Test("the current Month is shown with its figures")
    func showsCurrentMonth() async throws {
        let model = try await makeReadModel(try ReportExample.movements())

        #expect(model.report?.month == fixture.december)
        #expect(model.report?.spend.cents == 115_750)
        #expect(!model.isOutdated)
    }

    @Test("with nothing noted ever there are no figures")
    func hasNoFiguresWithNothingNoted() async throws {
        let model = try await makeReadModel([])

        #expect(model.isLoaded)
        #expect(model.report == nil)
    }

    @Test("a Month with nothing noted has figures, while others have Movements")
    func showsEmptyMonth() async throws {
        let model = try await makeReadModel(try ReportExample.monthsBefore())

        #expect(model.report?.isEmpty == true)
        #expect(model.report?.spend == .zero)
    }

    @Test("what is written later changes the figures")
    func followsWrites() async throws {
        let reports = fixture.makeRepository([try ReportExample.movement(1_800, on: "2026-12-27")])
        let model = fixture.makeModel(reports: reports)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.report?.spend.cents == 1_800 }

        reports.store([try ReportExample.movement(900, on: "2026-12-27")])
        await model.wait { $0.report?.spend.cents == 900 }

        #expect(model.report?.spend.cents == 900)
    }

    @Test("a first read that fails shows no figure")
    func failsWithNothingOnScreen() async throws {
        let model = fixture.makeModel(reports: fixture.makeRepository([], readFailure: .storageFailure))

        await model.observe()

        #expect(model.phase == .failed(fixture.december))
        #expect(model.report == nil)
    }

    @Test("a later read that fails keeps the figures, as outdated")
    func keepsFiguresOnLaterFailure() async throws {
        let model = try await makeModelThatFailedLater(try ReportExample.movements())

        #expect(model.isOutdated)
        #expect(model.report?.spend.cents == 115_750)
    }

    @Test("a later read that fails with nothing noted ever could not be read")
    func failsAfterNothingNoted() async throws {
        let model = try await makeModelThatFailedLater([])

        #expect(model.phase == .failed(fixture.december))
    }

    @Test("reading again with no figures goes back to loading")
    func loadsAgain() async throws {
        let model = fixture.makeModel(reports: fixture.makeRepository([], readFailure: .storageFailure))
        await model.observe()

        model.readAgain()

        #expect(model.phase == .loading(fixture.december))
    }

    @Test("reading again keeps the figures and the notice until the answer comes")
    func keepsOutdatedFigures() async throws {
        let reports = fixture.makeRepository(try ReportExample.movements())
        let model = try await makeModelThatFailedLater(reports)
        reports.stopFailing()

        model.readAgain()
        #expect(model.isOutdated)
        #expect(model.report != nil)

        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { !$0.isOutdated }
        #expect(model.report?.spend.cents == 115_750)
    }

    @Test("coming back after a failure reads again", arguments: [true, false])
    func readsAgainOnReturn(hadFigures: Bool) async throws {
        let model = try await makeModelThatFailedLater(hadFigures ? try ReportExample.movements() : [])
        let failedRequest = model.readRequest

        model.comeBack()

        #expect(model.readRequest != failedRequest)
    }

    @Test("coming back to figures that were read does not read them again")
    func keepsReadingOnReturn() async throws {
        let model = try await makeReadModel(try ReportExample.movements())
        let request = model.readRequest

        model.comeBack()

        #expect(model.readRequest == request)
    }

    /// Read once. Nobody is reading when it returns.
    private func makeReadModel(_ stored: [Movement]) async throws -> MonthReportModel {
        let model = fixture.makeModel(reports: fixture.makeRepository(stored))
        let reading = Task { await model.observe() }
        await model.wait { $0.isLoaded }
        reading.cancel()
        await reading.value
        return model
    }

    private func makeModelThatFailedLater(_ stored: [Movement]) async throws -> MonthReportModel {
        try await makeModelThatFailedLater(fixture.makeRepository(stored))
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeModelThatFailedLater(_ reports: InMemoryMonthReportRepository) async throws -> MonthReportModel {
        let model = fixture.makeModel(reports: reports)
        let reading = Task { await model.observe() }
        await model.wait { $0.isLoaded }
        reports.failReads(with: .storageFailure)
        await reading.value
        return model
    }
}
