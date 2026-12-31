import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// The page of a new Category opened from the pad or from the page of a Movement. `docs/product/categories.md`,
/// "A new Category".
@Suite(.timeLimit(.minutes(1)))
struct CategoryFromSearchTests {
    private let fixture = CategoriesFixture()

    @Test("it opens with the name of the search, and can be created at once")
    func opensWithName() async {
        let categories = fixture.makeRepository()
        let form = CategoryFormModel(newOf: .spend, named: "Mascotas", categories: categories)
        #expect(form.edited?.name == "Mascotas")
        #expect(form.edited?.mainAction == "Crear «Mascotas»")

        #expect(await form.create()?.name == "Mascotas")

        #expect(categories.stored.last?.name == "Mascotas")
    }

    @Test("over a pad with an Amount the action says that it saves too, whatever the name")
    func saysItSaves() throws {
        let form = CategoryFormModel(
            newOf: .spend, named: "Mascotas", saving: try Amount(cents: 1_800), categories: fixture.makeRepository())
        #expect(form.edited?.mainAction == "Crear y guardar S/\u{00A0}18.00")

        form.changeName(to: " ")

        #expect(form.edited?.mainAction == "Escribe un nombre")
    }

    @Test("the name it came with is no change, and another one or none is")
    func comparesWithName() {
        let form = CategoryFormModel(newOf: .spend, named: "Mascotas", categories: fixture.makeRepository())
        #expect(!form.hasChanges)

        form.changeName(to: "Mascotas ")
        #expect(!form.hasChanges)
        form.changeName(to: "Mascota")
        #expect(form.hasChanges)
        form.changeName(to: "")
        #expect(form.hasChanges)
        form.changeName(to: "Mascotas")
        #expect(!form.hasChanges)
        form.pick(.red)
        #expect(form.hasChanges)
    }
}
