import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// `docs/product/categories.md`, "A new Category", from Categorías.
@Suite(.timeLimit(.minutes(1)))
struct NewCategoryTests {
    private let fixture = CategoriesFixture()

    @Test("it starts with no name, in blue and with the fork and knife, and cannot be created")
    func startsEmpty() throws {
        let edited = try #require(makeForm().edited)

        #expect(edited.name.isEmpty)
        #expect(edited.colorID == "blue")
        #expect(edited.iconID == "food")
        #expect(!edited.canSave)
        #expect(edited.mainAction == "Escribe un nombre")
        #expect(edited.shownName == "Tu categoría")
        #expect(edited.title == "Categoría nueva")
    }

    @Test("Mascotas, in turquoise and with its icon, is stored as a Spend")
    func createsCategory() async throws {
        let categories = fixture.makeRepository()
        let form = makeForm(in: categories)
        form.changeName(to: "  Mascotas ")
        form.pick(.teal)
        form.pick(try icon("pets"))
        #expect(form.edited?.mainAction == "Crear «Mascotas»")

        let created = try #require(await form.create())

        #expect(created == categories.stored.last)
        #expect(created.name == "Mascotas")
        #expect(created.colorID == "teal")
        #expect(created.iconID == "pets")
        #expect(created.type == .spend)
    }

    @Test("from Ingresos it is an Income, and the example of its name is another")
    func createsIncome() async throws {
        let form = makeForm(.income)
        #expect(form.edited?.namePrompt == "ej. Sueldo")
        form.changeName(to: "Comida")

        #expect(await form.create()?.type == .income)
    }

    @Test("with only spaces it is not created", arguments: ["", "   "])
    func refusesBlankName(typed: String) async {
        let categories = fixture.makeRepository()
        let form = makeForm(in: categories)
        form.changeName(to: typed)

        #expect(await form.create() == nil)

        #expect(form.edited?.mainAction == "Escribe un nombre")
        #expect(categories.stored.count == 5)
    }

    @Test("a name, a colour or an icon is a change, and putting it back is none")
    func comparesWithStart() throws {
        let form = makeForm()
        #expect(!form.hasChanges)

        form.changeName(to: "M")
        #expect(form.hasChanges)
        form.changeName(to: "")
        #expect(!form.hasChanges)
        form.changeName(to: "  ")
        #expect(!form.hasChanges)

        form.pick(.red)
        #expect(form.hasChanges)
        form.pick(.blue)
        #expect(!form.hasChanges)

        form.pick(try icon("pets"))
        #expect(form.hasChanges)
        form.pick(try icon("food"))
        #expect(!form.hasChanges)
    }

    @Test("leaving says that it is not created")
    func warnsOfLoss() {
        #expect(makeForm().edited?.lossWarning == "La categoría no se crea y se pierde lo que elegiste.")
    }

    @Test("a second tap while it is created writes once")
    func createsOnce() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let categories = fixture.makeRepository(writeGate: gate)
        let form = makeForm(in: categories)
        form.changeName(to: "Mascotas")

        let first = Task { await form.create() }
        await form.wait { !$0.acceptsTaps }
        // It returns at once: were it to write, it would wait here for ever.
        #expect(await form.create() == nil)
        opening.finish()

        #expect(await first.value != nil)
        #expect(categories.stored.count == 6)
        #expect(!form.acceptsTaps)
    }

    private func makeForm(
        _ type: CategoryType = .spend, in categories: InMemoryCategoryRepository? = nil
    ) -> CategoryFormModel {
        CategoryFormModel(newOf: type, categories: categories ?? fixture.makeRepository())
    }

    private func icon(_ id: String) throws -> CategoryIcon {
        try #require(CategoryIcon.all.first { $0.id == id })
    }
}
