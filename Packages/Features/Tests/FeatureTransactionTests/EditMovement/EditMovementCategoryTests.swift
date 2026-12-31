import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct EditMovementCategoryTests {
    private let fixture: EditMovementFixture

    init() throws {
        fixture = try EditMovementFixture()
    }

    @Test("the Categories come in two groups, the type on the page first")
    func groupsByType() async throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))
        let observing = await model.open()
        defer { observing.cancel() }
        let spends = EditMovementModel.CategoryGroup(
            type: .spend, categories: [fixture.food, fixture.transport, fixture.otherSpends])
        let incomes = EditMovementModel.CategoryGroup(
            type: .income, categories: [fixture.salary, fixture.otherIncomes])

        #expect(model.categoryGroups(matching: "") == [spends, incomes])
        model.pick(fixture.salary)
        #expect(model.categoryGroups(matching: "") == [incomes, spends])
    }

    @Test("each group is in the pad's order")
    func keepsPadOrder() async throws {
        let use = CategoryUse(
            categoryID: fixture.transport.id,
            occurredAt: try OccurredAt(year: 2026, month: 11, day: 3, hour: 9, minute: 0, second: 0),
            savedAt: try FixedClock("2026-11-03T14:00:00Z").now)
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()], categoryUses: [use])
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        await model.wait { $0.categoryGroups(matching: "").first?.categories.first == fixture.transport }

        #expect(
            model.categoryGroups(matching: "").first?.categories
                == [fixture.transport, fixture.food, fixture.otherSpends])
    }

    @Test("the search looks in both types, and leaves out the group of the other type where it finds nothing")
    func searchesBothTypes() async throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.categoryGroups(matching: "sueld").map(\.type) == [.spend, .income])
        #expect(model.categoryGroups(matching: "otros").map(\.type) == [.spend, .income])
        #expect(
            model.categoryGroups(matching: "mascotas") == [
                EditMovementModel.CategoryGroup(type: .spend, categories: [])
            ])
    }
}
