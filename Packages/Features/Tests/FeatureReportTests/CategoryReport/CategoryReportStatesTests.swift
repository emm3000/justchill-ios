import CoreDomain
import CoreTesting
import Testing

@testable import FeatureReport

/// The table of states of the page of a Category in `docs/product/report.md`.
@Suite(.timeLimit(.minutes(1)))
struct CategoryReportStatesTests {
    private let fixture: ReportFixture
    private let reports: InMemoryMonthReportRepository

    init() throws {
        fixture = try ReportFixture()
        reports = fixture.makeRepository(try ReportExample.movements())
    }

    @Test("before anything is read the page has the name it had in Resumen")
    func startsLoading() {
        let model = fixture.makeCategoryModel(reports: reports)

        #expect(model.phase == .loading)
        #expect(model.name == "Comida")
    }

    @Test("the page shows its Spends of that Month")
    func showsCategory() async {
        let (model, reading) = await makeReadingModel()
        defer { reading.cancel() }

        #expect(model.report?.spend.cents == 75_250)
        #expect(model.report?.movements.count == 16)
    }

    @Test("the Spends with no Category have a page too")
    func showsUncategorized() async {
        let (model, reading) = await makeReadingModel(of: nil)
        defer { reading.cancel() }

        #expect(model.name == "Sin categoría")
        #expect(model.report?.spend.cents == 500)
    }

    @Test("a new name reaches the title")
    func followsName() async {
        let (model, reading) = await makeReadingModel()
        defer { reading.cancel() }

        reports.store(categories: [ReportExample.category("food", "Almuerzos", iconID: "food", colorID: "orange")])
        await model.wait { $0.name != "Comida" }

        #expect(model.name == "Almuerzos")
    }

    @Test("when the last Spend leaves, the page stays with nothing in it")
    func staysWithNothing() async throws {
        let (model, reading) = await makeReadingModel()
        defer { reading.cancel() }

        reports.store(try ReportExample.monthsBefore())
        await model.wait { $0.report?.movements.isEmpty == true }

        #expect(model.report?.spend == .zero)
        #expect(model.name == "Comida")
    }

    @Test("a Category deleted meanwhile leaves its name and no figures")
    func losesCategory() async {
        let (model, reading) = await makeReadingModel()
        defer { reading.cancel() }

        reports.store(categories: [ReportExample.transport])
        await model.wait { $0.report == nil }

        #expect(model.isLoaded)
        #expect(model.name == "Comida")
    }

    @Test("a first read that fails shows no figure")
    func failsWithNothingOnScreen() async {
        reports.failNextReads(with: .storageFailure)
        let model = fixture.makeCategoryModel(reports: reports)

        await model.observe()

        #expect(model.phase == .failed)
        #expect(model.report == nil)
    }

    @Test("a later read that fails keeps the page, as outdated")
    func keepsPageOnLaterFailure() async {
        let model = await makeModelThatFailedLater()

        #expect(model.isOutdated)
        #expect(model.report?.spend.cents == 75_250)
    }

    @Test("reading again with nothing on screen goes back to loading")
    func loadsAgain() async {
        reports.failNextReads(with: .storageFailure)
        let model = fixture.makeCategoryModel(reports: reports)
        await model.observe()

        model.readAgain()

        #expect(model.phase == .loading)
    }

    @Test("reading again keeps the page and the notice until the answer comes")
    func keepsOutdatedPage() async {
        let model = await makeModelThatFailedLater()
        reports.stopFailing()

        model.readAgain()
        #expect(model.isOutdated)

        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { !$0.isOutdated }
        #expect(model.report != nil)
    }

    @Test("coming back after a failure reads again")
    func readsAgainOnReturn() async {
        let model = await makeModelThatFailedLater()
        let failedAttempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt != failedAttempt)
    }

    @Test("a Month that ends while the page is open becomes a closed one", arguments: DayChange.allCases)
    func closesMonth(change: DayChange) async throws {
        // 31 Dec 2026, 23:59 in Lima.
        let clock = try MovableClock("2027-01-01T04:59:00Z")
        let model = fixture.makeCategoryModel(reports: reports, clock: clock)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.isLoaded }
        #expect(model.report?.isCurrent == true)

        try clock.move(to: "2027-01-01T05:00:00Z")
        switch change {
        case .midnight: model.dayChanged()
        case .comingBack: model.comeBack()
        }

        #expect(model.report?.month == fixture.december)
        #expect(model.report?.isCurrent == false)
    }

    /// Read once, and still reading. The caller cancels the task.
    private func makeReadingModel(
        of category: CoreDomain.Category? = ReportExample.food
    ) async -> (CategoryReportModel, Task<Void, Never>) {
        let model = fixture.makeCategoryModel(of: category, reports: reports)
        let reading = Task { await model.observe() }
        await model.wait { $0.isLoaded }
        return (model, reading)
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeModelThatFailedLater() async -> CategoryReportModel {
        let (model, reading) = await makeReadingModel()
        reports.failReads(with: .storageFailure)
        await reading.value
        return model
    }
}
