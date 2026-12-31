import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// `docs/product/categories.md`, "Deleting".
@Suite(.timeLimit(.minutes(1)))
struct DeleteCategoryTests {
    private let fixture = CategoriesFixture()

    @Test("it is deleted with the name that is stored, whatever was typed")
    func deletes() async {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        defer { reading.cancel() }
        form.changeName(to: "Almuerzos")

        #expect(await form.delete() == fixture.food)

        #expect(!categories.stored.contains { $0.id == fixture.food.id })
    }

    @Test("the last one can be deleted too")
    func deletesLastOne() async {
        let categories = fixture.makeRepository([fixture.food])
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        defer { reading.cancel() }

        #expect(await form.delete() != nil)

        #expect(categories.stored.isEmpty)
    }

    @Test("while the page leaves, its own delete does not say that it is no longer there")
    func keepsPageWhileLeaving() async {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        _ = await form.delete()

        // The failure comes after the delete, so once the reading ends the page has heard of both.
        categories.failReads(with: .storageFailure)
        await reading.value

        #expect(form.edited?.title == "Comida")
        #expect(form.movements == 142)
    }

    @Test("the count follows the ledger")
    func followsCount() async {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        defer { reading.cancel() }
        #expect(form.movements == 142)

        categories.changeMovementCount(of: fixture.food.id, to: 1)
        await form.wait { $0.movements == 1 }
    }

    @Test("after a later read that fails nobody knows how many there are")
    func forgetsCount() async {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)

        categories.failReads(with: .storageFailure)
        await reading.value

        #expect(form.movements == nil)
    }

    @Test("a delete that fails is said in the question, and what was changed stays")
    func saysFailure() async {
        let (form, reading) = await fixture.openPage(
            of: fixture.food, in: fixture.makeRepository(writeFailure: .storageFailure))
        defer { reading.cancel() }
        form.changeName(to: "Almuerzos")

        #expect(await form.delete() == nil)

        #expect(form.answer?.text == "No se borró. Prueba otra vez")
        #expect(form.answer?.place == .inDeletion)
        #expect(form.edited?.name == "Almuerzos")
        #expect(form.acceptsTaps)
    }

    @Test("the failure goes with the question that said it")
    func forgetsFailure() async {
        let (form, reading) = await fixture.openPage(
            of: fixture.food, in: fixture.makeRepository(writeFailure: .storageFailure))
        defer { reading.cancel() }
        _ = await form.delete()

        form.deletionClosed()

        #expect(form.answer == nil)
    }

    @Test("closing the question leaves what the save answered")
    func keepsSaveFailure() async {
        let (form, reading) = await fixture.openPage(
            of: fixture.food, in: fixture.makeRepository(writeFailure: .storageFailure))
        defer { reading.cancel() }
        form.pick(.red)
        _ = await form.save()

        form.deletionClosed()

        #expect(form.answer == .saveFailed)
    }

    @Test("one that is already gone says so in place of the page")
    func saysGone() async throws {
        let categories = fixture.makeRepository()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: categories)
        // The page does not hear of the other delete.
        reading.cancel()
        await reading.value
        try await categories.delete(fixture.food.id)

        #expect(await form.delete() == nil)

        #expect(form.phase == .gone)
    }

    @Test("a second tap while it deletes does nothing, and nothing can be changed")
    func deletesOnce() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let (form, reading) = await fixture.openPage(of: fixture.food, in: fixture.makeRepository(writeGate: gate))
        defer { reading.cancel() }

        let first = Task { await form.delete() }
        await form.wait { !$0.acceptsTaps }
        // It returns at once: were it to write, it would wait here for ever.
        #expect(await form.delete() == nil)
        form.changeName(to: "Otra")
        #expect(form.edited?.name == "Comida")
        opening.finish()

        #expect(await first.value == fixture.food)
    }
}
