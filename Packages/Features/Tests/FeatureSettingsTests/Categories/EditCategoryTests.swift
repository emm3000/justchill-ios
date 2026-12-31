import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// `docs/product/categories.md`, "The page of a Category" and the examples of "Changing".
@Suite(.timeLimit(.minutes(1)))
struct EditCategoryTests {
    private let fixture = CategoriesFixture()

    @Test("it opens with what is stored, and nothing to save")
    func startsWithStored() async throws {
        let (form, reading) = await fixture.openPage(of: fixture.food, in: fixture.makeRepository())
        defer { reading.cancel() }

        let edited = try #require(form.edited)
        #expect(edited.name == "Comida")
        #expect(edited.iconID == "food")
        #expect(edited.colorID == "orange")
        #expect(edited.title == "Comida")
        #expect(edited.mainAction == "Guardar cambios")
        #expect(!edited.hasChanges)
        #expect(!edited.canSave)
    }

    @Test("before it is read the page is loading, and nothing can be changed or written")
    func offersNothingBeforeReading() async {
        let categories = fixture.makeRepository()
        let form = CategoryFormModel(for: fixture.food.id, categories: categories)

        form.changeName(to: "Almuerzos")

        #expect(form.phase == .loading)
        #expect(!form.hasChanges)
        #expect(await form.save() == false)
        #expect(await form.delete() == nil)
        #expect(categories.stored.count == 5)
    }

    @Test("a first read that fails says so, and reading again loads")
    func failsToRead() async {
        let form = CategoryFormModel(
            for: fixture.food.id, categories: fixture.makeRepository(readFailure: .storageFailure))
        await form.observe()
        #expect(form.phase == .failed)
        let failedAttempt = form.readAttempt

        form.readAgain()

        #expect(form.phase == .loading)
        #expect(form.readAttempt != failedAttempt)
    }

    @Test("a new name is saved, and the icon and the colour are left as they were")
    func savesName() async throws {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        defer { reading.cancel() }
        form.changeName(to: "Almuerzos ")

        #expect(await form.save())

        let saved = try #require(categories.stored.first { $0.id == fixture.food.id })
        #expect(saved.name == "Almuerzos")
        #expect(saved.iconID == "food")
        #expect(saved.colorID == "orange")
    }

    @Test(
        "its own name in capitals is saved, and so is one of the other type", arguments: ["COMIDA", "sueldo"])
    func savesAllowedName(typed: String) async {
        let (form, reading) = await fixture.openPage(of: fixture.food, in: fixture.makeRepository())
        defer { reading.cancel() }
        form.changeName(to: typed)

        #expect(await form.save())
    }

    @Test("the name of another of its type is refused")
    func refusesTakenName() async {
        let (form, reading) = await fixture.openPage(of: fixture.food, in: fixture.makeRepository())
        defer { reading.cancel() }
        form.changeName(to: "transporte")

        #expect(await form.save() == false)

        #expect(form.answer == .nameTaken)
    }

    @Test("a space at the end of the name is no change")
    func ignoresOuterSpaces() async {
        let (form, reading) = await fixture.openPage(of: fixture.food, in: fixture.makeRepository())
        defer { reading.cancel() }

        form.changeName(to: "Comida ")

        #expect(!form.hasChanges)
    }

    @Test("with the name empty it cannot be saved, and leaving it asks")
    func refusesBlankName() async {
        let (form, reading) = await fixture.openPage(of: fixture.food, in: fixture.makeRepository())
        defer { reading.cancel() }

        form.changeName(to: " ")

        #expect(form.edited?.mainAction == "Escribe un nombre")
        #expect(form.edited?.canSave == false)
        #expect(form.hasChanges)
        #expect(form.edited?.lossWarning == "Se pierde lo que cambiaste en «Comida».")
    }

    @Test("an icon that nobody knows is still stored after another name")
    func keepsUnknownIcon() async throws {
        let space = CategoriesFixture.makeCategory("Espacio", iconID: "spaceship", colorID: "teal")
        let categories = fixture.makeRepository([space])
        let (form, reading) = await fixture.openPage(of: space, in: categories)
        defer { reading.cancel() }
        form.changeName(to: "Viajes")

        #expect(await form.save())

        #expect(categories.stored.first?.iconID == "spaceship")
    }

    @Test("the icon it has goes first, also when another is picked")
    func putsStoredIconFirst() async throws {
        let (form, reading) = await fixture.openPage(of: fixture.transport, in: fixture.makeRepository())
        defer { reading.cancel() }

        form.pick(try #require(CategoryIcon.all.last))

        let icons = try #require(form.edited).icons(matching: "")
        #expect(icons.prefix(3).map(\.id) == ["car", "food", "fast_food"])
        #expect(icons.count == 70)
    }

    @Test("nothing changes while it saves")
    func holdsWhileSaving() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: fixture.makeRepository(writeGate: gate))
        defer { reading.cancel() }
        form.pick(.red)
        let saving = Task { await form.save() }
        await form.wait { !$0.acceptsTaps }

        form.changeName(to: "Otra")
        form.pick(.green)

        #expect(form.edited?.name == "Comida")
        #expect(form.edited?.colorID == "red")
        #expect(await form.save() == false)
        #expect(await form.delete() == nil)
        opening.finish()
        #expect(await saving.value)
    }
}
