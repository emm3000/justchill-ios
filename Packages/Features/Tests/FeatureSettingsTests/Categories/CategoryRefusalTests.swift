import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// `docs/product/categories.md`, "The refusals", on a new Category and on one that exists.
@Suite(.timeLimit(.minutes(1)))
struct CategoryRefusalTests {
    private let fixture = CategoriesFixture()

    @Test("a new one with a taken name is refused under the name, and what was typed stays")
    func refusesTakenName() async {
        let form = CategoryFormModel(newOf: .spend, categories: fixture.makeRepository())
        form.changeName(to: "exitos")

        #expect(await form.create() == nil)

        #expect(form.answer?.text == "Ya tienes una categoría con ese nombre")
        #expect(form.answer?.place == .underName)
        #expect(form.edited?.name == "exitos")
        #expect(form.acceptsTaps)
    }

    @Test("the name of Sin categoría is refused under the name", arguments: CategoryType.allCases)
    func refusesReservedName(type: CategoryType) async {
        let form = CategoryFormModel(newOf: type, categories: fixture.makeRepository())
        form.changeName(to: "sin categoria")

        #expect(await form.create() == nil)

        #expect(form.answer?.text == "«Sin categoría» es para lo que no tiene una. Prueba con otro nombre")
        #expect(form.answer?.place == .underName)
    }

    @Test("a new one that could not be stored is said over the main action")
    func saysCreateFailure() async {
        let form = CategoryFormModel(newOf: .spend, categories: fixture.makeRepository(writeFailure: .storageFailure))
        form.changeName(to: "Mascotas")

        #expect(await form.create() == nil)

        #expect(form.answer?.text == "No se guardó. Prueba otra vez")
        #expect(form.answer?.place == .overMainAction)
    }

    @Test("a change that could not be stored is said over the main action")
    func saysSaveFailure() async {
        let (form, reading) = await fixture.openPage(
            of: fixture.food, in: fixture.makeRepository(writeFailure: .storageFailure))
        defer { reading.cancel() }
        form.pick(.red)

        #expect(await form.save() == false)

        #expect(form.answer?.text == "No se guardó. Prueba otra vez")
        #expect(form.answer?.place == .overMainAction)
        #expect(form.edited?.colorID == "red")
    }

    @Test(
        "a refusal leaves with the next change of name, icon or colour",
        arguments: [
            { $0.changeName(to: "Comidas") },
            { $0.pick(.red) },
            { form in CategoryIcon.all.last.map { form.pick($0) } },
        ] as [@MainActor (CategoryFormModel) -> Void])
    func forgetsAnswer(change: @MainActor (CategoryFormModel) -> Void) async {
        let form = CategoryFormModel(newOf: .spend, categories: fixture.makeRepository())
        form.changeName(to: "Comida")
        _ = await form.create()
        #expect(form.answer != nil)

        change(form)

        #expect(form.answer == nil)
    }

    @Test("a refusal leaves with the next try")
    func forgetsAnswerOnNextTry() async {
        let categories = fixture.makeRepository(writeFailure: .storageFailure)
        let form = CategoryFormModel(newOf: .spend, categories: categories)
        form.changeName(to: "Mascotas")
        _ = await form.create()
        categories.stopFailing()

        #expect(await form.create() != nil)

        #expect(form.answer == nil)
    }
}
