import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// The table of states of the list in `docs/product/categories.md`, and its worked examples.
@Suite(.timeLimit(.minutes(1)))
struct CategoriesModelTests {
    private let fixture = CategoriesFixture()

    @Test("before anything is read the list is loading, on Gastos")
    func startsLoading() {
        let model = CategoriesModel(categories: fixture.makeRepository())

        #expect(model.phase == .loading)
        #expect(model.type == .spend)
    }

    @Test("the most used go first, and the rest by name, ignoring accents")
    func ordersCategories() async {
        let (model, reading) = await openList(fixture.makeRepository())
        defer { reading.cancel() }

        #expect(names(in: model) == ["Comida", "Transporte", "Éxitos", "Ropa"])
        #expect(model.contents?.categories.map(\.movements) == [142, 80, 0, 0])
    }

    @Test("Gastos ends with the Spends that have no Category")
    func countsUncategorized() async {
        let (model, reading) = await openList(fixture.makeRepository())
        defer { reading.cancel() }

        #expect(model.contents?.uncategorized == 3)
    }

    @Test("with every Spend in a Category there is no such row")
    func hidesUncategorized() async {
        let (model, reading) = await openList(fixture.makeRepository(uncategorizedSpends: 0))
        defer { reading.cancel() }

        #expect(model.contents != nil)
        #expect(model.contents?.uncategorized == nil)
    }

    @Test("Ingresos has only its own, and nothing with no Category")
    func showsIncome() async {
        let (model, reading) = await openList(fixture.makeRepository())
        defer { reading.cancel() }

        model.type = .income

        #expect(names(in: model) == ["Sueldo"])
        #expect(model.contents?.uncategorized == nil)
    }

    @Test("with no Category of Gasto, the row with no Category stays")
    func keepsUncategorizedAlone() async {
        let (model, reading) = await openList(fixture.makeRepository([fixture.salary]))
        defer { reading.cancel() }

        #expect(model.contents?.categories == [])
        #expect(model.contents?.uncategorized == 3)
    }

    @Test("a first read that fails shows nothing of either type", arguments: CategoryType.allCases)
    func failsWithNothingOnScreen(type: CategoryType) async {
        let model = CategoriesModel(categories: fixture.makeRepository(readFailure: .storageFailure))
        model.type = type

        await model.observe()

        #expect(model.phase == .failed)
    }

    @Test("a later read that fails keeps the rows, as outdated")
    func keepsRowsOnLaterFailure() async {
        let model = await makeModelThatFailedLater(fixture.makeRepository())

        #expect(names(in: model) == ["Comida", "Transporte", "Éxitos", "Ropa"])
        #expect(model.isOutdated)
    }

    @Test("a later read that fails says that a type with no rows could not be read, and keeps the other")
    func failsForTypeWithNoRows() async {
        let model = await makeModelThatFailedLater(fixture.makeRepository([fixture.food]))

        model.type = .income
        #expect(model.phase == .failed)

        model.type = .spend
        #expect(names(in: model) == ["Comida"])
    }

    @Test("reading again with nothing on screen goes back to loading")
    func loadsAgain() async {
        let model = CategoriesModel(categories: fixture.makeRepository(readFailure: .storageFailure))
        await model.observe()
        let failedAttempt = model.readAttempt

        model.readAgain()

        #expect(model.phase == .loading)
        #expect(model.readAttempt != failedAttempt)
    }

    @Test("coming back after a failure keeps the rows, outdated, until the answer comes")
    func readsAgainOnReturn() async {
        let model = await makeModelThatFailedLater(fixture.makeRepository())
        let failedAttempt = model.readAttempt

        model.comeBack()
        #expect(model.readAttempt != failedAttempt)
        #expect(model.isOutdated)

        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { !$0.isOutdated }
        #expect(names(in: model) == ["Comida", "Transporte", "Éxitos", "Ropa"])
    }

    @Test("coming back to rows that were read does not read them again")
    func keepsReadingOnReturn() async {
        let (model, reading) = await openList(fixture.makeRepository())
        defer { reading.cancel() }
        let attempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt == attempt)
    }

    @Test("a Category created on the page behind is in the list, by name among those with no Movements")
    func followsWrites() async throws {
        let categories = fixture.makeRepository()
        let (model, reading) = await openList(categories)
        defer { reading.cancel() }

        _ = try await categories.add(CategoryDraft(name: "Mascotas", iconID: "pets", colorID: "teal", type: .spend))
        await model.wait { $0.contents?.categories.count == 5 }

        #expect(names(in: model) == ["Comida", "Transporte", "Éxitos", "Mascotas", "Ropa"])
    }

    private func names(in model: CategoriesModel) -> [String]? {
        model.contents?.categories.map(\.category.name)
    }

    /// The caller cancels the reading.
    private func openList(_ categories: InMemoryCategoryRepository) async -> (CategoriesModel, Task<Void, Never>) {
        let model = CategoriesModel(categories: categories)
        let reading = Task { await model.observe() }
        await model.wait { $0.phase != .loading }
        return (model, reading)
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeModelThatFailedLater(_ categories: InMemoryCategoryRepository) async -> CategoriesModel {
        let (model, reading) = await openList(categories)
        categories.failReads(with: .storageFailure)
        await reading.value
        return model
    }
}
