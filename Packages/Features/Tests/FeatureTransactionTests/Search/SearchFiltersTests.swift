import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// "The filters" and "It follows the ledger" in `docs/product/search.md`.
@Suite(.timeLimit(.minutes(1)))
struct SearchFiltersTests {
    private let fixture: SearchFixture
    private let transport = SearchExample.transport.id
    private let food = SearchExample.food.id

    init() throws {
        fixture = try SearchFixture()
    }

    @Test("a tap chooses a Category, and another takes it out")
    func togglesCategory() {
        let model = fixture.makeModel()

        model.toggle(transport)
        model.toggle(food)
        #expect(model.chosenCategoryIDs == [transport, food])

        model.toggle(transport)
        #expect(model.chosenCategoryIDs == [food])
    }

    @Test("taking out the filters keeps the word")
    func keepsWord() throws {
        let model = fixture.makeModel()
        model.typedText = "gimnasio"
        model.toggle(transport)
        model.limitAmounts(from: try #require(TypedRangeEnd("10")), to: try #require(TypedRangeEnd("50")))

        model.removeFilters()

        #expect(model.filter == MovementFilter(word: FilterWord("gimnasio")))
    }

    @Test("closing «Monto» with nothing typed takes the range out")
    func removesRange() throws {
        let model = fixture.makeModel()
        model.limitAmounts(from: try #require(TypedRangeEnd("10")), to: .empty)

        model.limitAmounts(from: .empty, to: .empty)

        #expect(model.phase == .nothingAsked)
    }

    @Test("a deleted Category leaves the filter, and the word stays")
    func forgetsDeletedCategory() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        model.toggle(transport)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.foundIDs == ["1", "4"] }

        fixture.repository.deleteElsewhere(transport)
        await model.wait { $0.foundIDs == ["1", "4", "6"] }

        #expect(model.chosenCategoryIDs.isEmpty)
    }

    @Test("when the only thing asked was a Category that is deleted, nothing is asked")
    func asksNothingWithoutCategory() async {
        let model = fixture.makeModel()
        model.toggle(transport)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }

        fixture.repository.deleteElsewhere(transport)

        await model.wait { $0.phase == .nothingAsked }
    }

    @Test("a Movement changed, deleted and brought back from its page changes what is found")
    func followsPage() async throws {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }

        var change = MovementChange()
        change.amount = try Amount(cents: 3_000)
        try await fixture.repository.save(change, to: MovementID("4"), today: SearchExample.today)
        await model.wait { $0.found?.summaryLines.map(\.text) == ["3 movimientos, S/\u{00A0}82.50"] }

        let deleted = try await fixture.repository.delete(MovementID("4"))
        await model.wait { $0.found?.summaryLines.map(\.text) == ["2 movimientos, S/\u{00A0}52.50"] }

        try await fixture.repository.undoDeleting(deleted)
        await model.wait { $0.found?.summaryLines.map(\.text) == ["3 movimientos, S/\u{00A0}82.50"] }
    }

    @Test("the Categories come in two groups, Spends first, and a group with none is left out")
    func groupsCategories() async {
        let model = fixture.makeModel()
        let reading = Task { await model.observeCategories() }
        defer { reading.cancel() }
        await model.wait { $0.categoriesPhase == .ready }

        let all = model.categoryGroups(matching: "")
        #expect(all.map(\.type) == [.spend, .income])
        #expect(all.map { $0.categories.map(\.name) } == [["Comida", "Transporte"], ["Sueldo"]])
        #expect(model.categoryGroups(matching: "TRANS").map { $0.categories.map(\.name) } == [["Transporte"]])
        #expect(model.categoryGroups(matching: "gimnasio").isEmpty)
    }

    @Test("a new name of a chosen Category shows by itself")
    func followsName() async throws {
        let categories = InMemoryCategoryRepository(
            categories: SearchExample.liveCategories, clock: FixedClock(now: SearchExample.noon))
        let model = fixture.makeModel(categories: categories)
        model.toggle(transport)
        let reading = Task { await model.observeCategories() }
        defer { reading.cancel() }
        await model.wait { $0.chosenCategories.map(\.name) == ["Transporte"] }

        try await categories.edit(transport, with: CategoryChanges(name: "Pasajes"))

        await model.wait { $0.chosenCategories.map(\.name) == ["Pasajes"] }
    }

    @Test("each try to read the Categories that fails counts")
    func countsFailedCategories() async {
        let model = fixture.makeModel(categories: FailingCategoryRepository(failure: .storageFailure))
        for number in 1...2 {
            let reading = Task { await model.observeCategories() }
            await model.wait { $0.failedCategoryReads == number }
            reading.cancel()
            await reading.value
        }

        #expect(model.categoriesPhase == .failed)
    }

    @Test("Categories that cannot be read say so, and coming back reads them again")
    func failsCategories() async {
        let model = fixture.makeModel(categories: FailingCategoryRepository(failure: .storageFailure))
        let reading = Task { await model.observeCategories() }
        defer { reading.cancel() }
        await model.wait { $0.categoriesPhase == .failed }
        let attempt = model.categoriesAttempt

        model.comeBack()

        #expect(model.categoriesAttempt == attempt + 1)
    }
}
