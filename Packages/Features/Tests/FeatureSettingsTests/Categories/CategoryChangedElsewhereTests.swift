import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// `docs/product/categories.md`: "If it changes elsewhere while the page is open", and "It is no longer there".
@Suite(.timeLimit(.minutes(1)))
struct CategoryChangedElsewhereTests {
    private let fixture = CategoriesFixture()

    @Test("what was not touched takes the new value, and what was touched stays")
    func mergesChange() async throws {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        defer { reading.cancel() }
        form.pick(.red)

        try await categories.edit(fixture.food.id, with: CategoryChanges(name: "Almuerzos", colorID: "pink"))
        await form.wait { $0.edited?.title == "Almuerzos" }

        #expect(form.edited?.name == "Almuerzos")
        #expect(form.edited?.colorID == "red")
    }

    @Test("what was put back by hand counts as not touched")
    func mergesOverPutBack() async throws {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        defer { reading.cancel() }
        form.changeName(to: "Comid")
        form.changeName(to: "Comida")
        form.pick(.red)
        form.pick(.orange)

        try await categories.edit(fixture.food.id, with: CategoryChanges(name: "Almuerzos", colorID: "pink"))
        await form.wait { $0.edited?.title == "Almuerzos" }

        #expect(form.edited?.name == "Almuerzos")
        #expect(form.edited?.colorID == "pink")
        #expect(!form.hasChanges)
    }

    @Test("a Movement noted elsewhere does not take away the space that is being typed")
    func keepsTypedSpace() async {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        defer { reading.cancel() }
        form.changeName(to: "Comida ")

        categories.changeMovementCount(of: fixture.food.id, to: 143)
        await form.wait { $0.movements == 143 }

        #expect(form.edited?.name == "Comida ")
    }

    @Test("only what was touched is written over what is stored at that moment")
    func writesOnlyTouched() async throws {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        // The page does not hear of what follows.
        reading.cancel()
        await reading.value
        form.pick(.red)
        try await categories.edit(fixture.food.id, with: CategoryChanges(name: "Almuerzos"))

        #expect(await form.save())

        let saved = try #require(categories.stored.first { $0.id == fixture.food.id })
        #expect(saved.name == "Almuerzos")
        #expect(saved.colorID == "red")
    }

    @Test("one deleted elsewhere is no longer there, and there is nothing to lose")
    func saysGone() async throws {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        defer { reading.cancel() }
        form.changeName(to: "Almuerzos")

        try await categories.delete(fixture.food.id)
        await form.wait { $0.phase == .gone }

        #expect(!form.hasChanges)
        #expect(await form.save() == false)
    }

    @Test("one that was never there says so")
    func saysNeverThere() async {
        let (form, reading) = await fixture.openPage(of: fixture.food, in: fixture.makeRepository([fixture.salary]))
        defer { reading.cancel() }

        #expect(form.phase == .gone)
    }

    @Test("a save that finds it gone says so in place of the page")
    func saysGoneAtSave() async throws {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        // The page does not hear of the delete.
        reading.cancel()
        await reading.value
        form.pick(.red)
        try await categories.delete(fixture.food.id)

        #expect(await form.save() == false)

        #expect(form.phase == .gone)
        #expect(form.answer == nil)
        #expect(form.acceptsTaps)
    }

    @Test("a later read that fails leaves the page as it was, and it can still be saved")
    func keepsPageOnLaterFailure() async {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        form.changeName(to: "Almuerzos")

        categories.failReads(with: .storageFailure)
        await reading.value

        #expect(form.edited?.name == "Almuerzos")
        #expect(form.answer == nil)
        #expect(await form.save())
    }
}
