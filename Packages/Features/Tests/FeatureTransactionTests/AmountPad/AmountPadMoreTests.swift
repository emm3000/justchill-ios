import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct AmountPadMoreTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("a tap on Guardar sin categoría saves the Movement with no Category")
    func savesWithoutCategory() async {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        _ = await model.save(in: nil)

        #expect(movements.stored.map(\.categoryID) == [nil])
    }

    @Test("with no Amount a tap on Guardar sin categoría saves nothing")
    func refusesNoAmount() async {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        _ = await model.save(in: nil)

        #expect(movements.stored.isEmpty)
    }

    @Test("a tap on Guardar sin categoría with no Amount asks for it")
    func asksForAmount() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }

        _ = await model.save(in: nil)

        #expect(model.prompt == .missingAmount)
    }

    @Test("a failed save with no Category keeps what was typed")
    func keepsWhatWasTyped() async {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(writeFailure: .storageFailure))
        let observing = await model.open()
        defer { observing.cancel() }
        model.change(to: .income)
        model.type(.one, .eight)

        _ = await model.save(in: nil)

        #expect(model.type == .income)
        #expect(model.typedAmount.shown == "18")
    }

    @Test("a failed save with no Category says so on the pad")
    func saysSaveFailed() async {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(writeFailure: .storageFailure))
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        _ = await model.save(in: nil)

        #expect(model.prompt == .saveFailed)
    }

    @Test("Más lists the Categories that have no place on the pad too")
    func listsEveryCategory() async {
        let categories = (1...13).map { Category(id: "\($0)", name: "\($0)", type: .spend, order: Double($0)) }
        let model = fixture.makeModel(
            categories: InMemoryCategoryRepository(categories: categories, clock: fixture.decemberNoon))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.allCategories == categories)
    }

    @Test("Más lists the Categories of its type")
    func listsType() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }

        model.change(to: .income)

        #expect(model.allCategories == [fixture.salary])
    }

    @Test(
        "with no Amount Más is titled by the question of the type",
        arguments: [(MovementType.spend, "¿En qué?"), (.income, "¿De dónde vino?")])
    func asksByType(type: MovementType, expected: String) {
        let sheet = MoreCategoriesSheet(
            type: type, amount: .zero, categories: [], newName: { _ in nil }, onTap: { _ in }, onLeaveForNew: { _ in })

        #expect(sheet.title == expected)
    }

    @Test(
        "once there is an Amount the title of Más says a tap saves",
        arguments: [
            (MovementType.spend, "¿En qué? Toca y queda guardado"),
            (.income, "¿De dónde vino? Toca y queda guardado"),
        ])
    func saysTapSaves(type: MovementType, expected: String) throws {
        let sheet = MoreCategoriesSheet(
            type: type, amount: try Amount(cents: 1_800), categories: [], newName: { _ in nil }, onTap: { _ in },
            onLeaveForNew: { _ in })

        #expect(sheet.title == expected)
    }
}
