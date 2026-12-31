import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct AmountPadCategoriesTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("before anything is read the pad is reading, and its keys already work")
    func typesWhileReading() {
        let model = fixture.makeModel()

        model.type(.one, .eight)

        #expect(model.phase == .reading)
        #expect(model.typedAmount.shown == "18")
    }

    @Test("the pad offers the Categories of its type")
    func offersType() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.phase == .ready([fixture.food, fixture.transport]))
        model.change(to: .income)
        #expect(model.phase == .ready([fixture.salary]))
    }

    @Test("the Category used most in the last three Months comes first")
    func ordersByUse() async throws {
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(categoryUses: [try makeUse(of: fixture.transport, month: 11)]))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.phase == .ready([fixture.transport, fixture.food]))
    }

    @Test("a new Month orders the Categories again with the pad open")
    func ordersAgainInNewMonth() async throws {
        let clock = try MovableClock("2026-12-31T17:00:00Z")
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(categoryUses: [try makeUse(of: fixture.transport, month: 12)]),
            clock: clock
        )
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(model.phase == .ready([fixture.food, fixture.transport]))

        try clock.move(to: "2027-01-01T05:00:00Z")
        model.dayChanged()

        #expect(model.phase == .ready([fixture.transport, fixture.food]))
    }

    @Test("eleven Categories get a place")
    func givesElevenPlaces() async {
        let categories = (1...13).map { Category(id: "\($0)", name: "\($0)", type: .spend, order: Double($0)) }
        let model = fixture.makeModel(
            categories: InMemoryCategoryRepository(categories: categories, clock: fixture.decemberNoon))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.phase == .ready(Array(categories.prefix(11))))
    }

    @Test("Accounts that cannot be read are a failure that keeps the Amount")
    func failsWithoutAccounts() async {
        let model = fixture.makeModel(accounts: FailingAccountRepository(failure: .storageFailure))
        model.type(.one, .eight)

        await model.observeUntilFailure()

        #expect(model.phase == .failed)
        #expect(model.typedAmount.shown == "18")
    }

    @Test("Categories that cannot be read are a failure")
    func failsWithoutCategories() async {
        let model = fixture.makeModel(categories: FailingCategoryRepository(failure: .storageFailure))

        await model.observeUntilFailure()

        #expect(model.phase == .failed)
    }

    @Test("with the past Movements unreadable the pad opens, in the order the Categories were created")
    func opensWithoutPastMovements() async {
        let model = fixture.makeModel(movements: FailingMovementRepository(failure: .storageFailure))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.phase == .ready([fixture.food, fixture.transport]))
    }

    @Test("reading again after a failure opens the pad")
    func readsAgain() async {
        let accounts = ScriptedAccountRepository(reads: [
            [.failure(.storageFailure)], [.success([fixture.cashAccount])],
        ])
        let model = fixture.makeModel(accounts: accounts)
        await model.observeUntilFailure()

        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.phase == .ready([fixture.food, fixture.transport]))
    }

    @Test("a later read that fails leaves the pad as it was")
    func keepsPadOnLaterFailure() async {
        let accounts = ScriptedAccountRepository(reads: [
            [.success([fixture.cashAccount]), .failure(.storageFailure)]
        ])
        let model = fixture.makeModel(accounts: accounts)

        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.phase == .ready([fixture.food, fixture.transport]))
    }

    private func makeUse(of category: CoreDomain.Category, month: Int) throws -> CategoryUse {
        CategoryUse(
            categoryID: category.id,
            occurredAt: try OccurredAt(year: 2026, month: month, day: 10, hour: 12, minute: 0, second: 0),
            savedAt: try FixedClock("2026-\(month)-10T17:00:00Z").now
        )
    }
}
