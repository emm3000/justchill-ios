import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureTransaction

/// A Category created on the way to a save. `docs/product/categories.md`, "A new Category".
@Suite(.timeLimit(.minutes(1)))
struct AmountPadNewCategoryTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test(
        "the search offers a name only when it can be created",
        arguments: [
            ("mascotas", .spend, "Mascotas"),
            ("  mascotas ", .spend, "Mascotas"),
            ("comida", .spend, nil),
            ("Cómida", .spend, nil),
            ("comida", .income, "Comida"),
            ("sin categoria", .spend, nil),
            ("", .spend, nil),
            ("   ", .spend, nil),
        ] as [(String, MovementType, String?)])
    func offersName(word: String, type: MovementType, expected: String?) async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }
        model.change(to: type)

        #expect(model.newName(from: word) == expected)
    }

    @Test("the page opens with the type of the pad, the name, and the Amount once there is one")
    func opensPage() async throws {
        let model = fixture.makeModel()
        #expect(model.newCategory(named: nil) == NewCategory(type: .spend, name: nil, amount: nil))

        model.change(to: .income)
        model.type(.one, .eight)

        let amount = try Amount(cents: 1_800)
        #expect(model.newCategory(named: "Mesada") == NewCategory(type: .income, name: "Mesada", amount: amount))
    }

    @Test("with an Amount, creating it saves the Movement in it once")
    func savesOnce() async throws {
        let movements = InMemoryMovementRepository()
        let categories = makeCategories()
        let model = fixture.makeModel(categories: categories, movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)
        let pets = try await categories.add(petsDraft)

        async let first = model.save(inCreated: pets)
        async let second = model.save(inCreated: pets)

        #expect(await [first, second].compactMap(\.self).count == 1)
        #expect(movements.stored.map(\.categoryID) == [pets.id])
        #expect(movements.stored.map(\.amount) == [try Amount(cents: 1_800)])
    }

    @Test("with no Amount, creating it saves nothing and asks for the Amount")
    func asksForAmount() async throws {
        let movements = InMemoryMovementRepository()
        let categories = makeCategories()
        let model = fixture.makeModel(categories: categories, movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(await model.save(inCreated: try categories.add(petsDraft)) == nil)

        #expect(movements.stored.isEmpty)
        #expect(model.prompt == .missingAmount)
        #expect(categories.stored.last?.name == "Mascotas")
    }

    @Test("when the Movement is not saved the Category stays in the list, and the second tap only saves")
    func keepsCategoryAfterFailure() async throws {
        let movements = InMemoryMovementRepository(writeFailure: .storageFailure)
        let categories = makeCategories()
        let model = fixture.makeModel(categories: categories, movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)
        let pets = try await categories.add(petsDraft)

        #expect(await model.save(inCreated: pets) == nil)
        #expect(model.prompt == .saveFailed)
        #expect(model.typedAmount.shown == "18")
        #expect(model.allCategories == [fixture.food, fixture.transport, pets])
        #expect(model.phase == .ready([fixture.food, fixture.transport, pets]))
        #expect(model.newName(from: "mascotas") == nil)
        movements.stopFailing()

        #expect(await model.save(in: pets.id) != nil)
        #expect(movements.stored.map(\.categoryID) == [pets.id])
        #expect(categories.stored.count == 4)
    }

    @Test("it can be tapped before any read brings it")
    func offersBeforeRead() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }
        let pets = Category(id: "pets", name: "Mascotas", type: .spend, order: 9)

        _ = await model.save(inCreated: pets)

        #expect(model.allCategories == [fixture.food, fixture.transport, pets])
    }

    @Test("the pad comes back as it was when the system closes the app on the page of the new one")
    func comesBack() async throws {
        let closedByTheSystem = fixture.makeModel()
        closedByTheSystem.change(to: .income)
        closedByTheSystem.type(.one, .eight)
        closedByTheSystem.pick(fixture.bankAccount.id)
        closedByTheSystem.pickDay(try Day(year: 2026, month: 12, day: 1))
        closedByTheSystem.changeNote(to: "Menú con Ana")
        _ = closedByTheSystem.newCategory(named: "Mesada")

        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.type == .income)
        #expect(model.typedAmount.shown == "18")
        #expect(model.account == fixture.bankAccount)
        #expect(try model.day == Day(year: 2026, month: 12, day: 1))
        #expect(model.noteText == "Menú con Ana")
    }

    @Test("after Deshacer the pad comes back, and the Category is still there")
    func staysAfterUndo() async throws {
        let movements = InMemoryMovementRepository()
        let categories = makeCategories()
        let model = fixture.makeModel(categories: categories, movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)
        let pets = try await categories.add(petsDraft)
        let saved = try #require(await model.save(inCreated: pets))
        try await movements.undoAdding(saved)

        let undone = fixture.makeModel(undone: saved, categories: categories, movements: movements)
        let observingUndone = await undone.open()
        defer { observingUndone.cancel() }

        #expect(undone.typedAmount.shown == "18")
        #expect(undone.prompt == .askCategoryAgain)
        #expect(undone.allCategories.contains(pets))
    }

    private var petsDraft: CategoryDraft {
        CategoryDraft(name: "Mascotas", iconID: "pets", colorID: "teal", type: .spend)
    }

    private func makeCategories() -> InMemoryCategoryRepository {
        InMemoryCategoryRepository(
            categories: [fixture.food, fixture.transport, fixture.salary], clock: fixture.decemberNoon)
    }
}
