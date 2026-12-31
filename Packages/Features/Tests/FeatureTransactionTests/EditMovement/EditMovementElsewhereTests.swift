import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct EditMovementElsewhereTests {
    private let fixture: EditMovementFixture

    init() throws {
        fixture = try EditMovementFixture()
    }

    @Test("a value changed elsewhere is shown, and the one changed on the page stays")
    func takesUntouchedValues() async throws {
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        movements.changeElsewhere(try fixture.makeLunch(note: "Cena"))
        await model.wait { $0.noteText == "Cena" }

        #expect(model.edited?.movement == (try fixture.makeLunch(cents: 2_500, note: "Cena")))
        #expect(await model.save())
        #expect(movements.stored == [try fixture.makeLunch(cents: 2_500, note: "Cena")])
    }

    @Test("a Movement deleted elsewhere is gone with what was changed, and shows as stored if it comes back")
    func saysItIsGone() async throws {
        let lunch = try fixture.makeLunch()
        let movements = InMemoryMovementRepository(movements: [lunch])
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        movements.deleteElsewhere(lunch.id)
        await model.wait { $0.phase == .gone }
        #expect(!model.hasChanges)
        movements.changeElsewhere(lunch)
        await model.wait { $0.edited != nil }

        #expect(model.edited?.movement == lunch)
    }

    @Test("a save of a Movement that was just deleted says that it is gone")
    func saysGoneAfterSave() async throws {
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(
                movements: [try fixture.makeLunch()], writeFailure: .movementNotFound))
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        #expect(await model.save() == false)

        #expect(model.phase == .gone)
        #expect(model.answer == nil)
    }

    @Test("a deleted Category reads as none, and saving another value keeps its link")
    func keepsDeletedCategory() async throws {
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
        let model = fixture.makeModel(
            movements: movements,
            categories: InMemoryCategoryRepository(
                categories: [fixture.transport], clock: fixture.mondayAfternoon))
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(model.edited?.category == nil)
        #expect(!model.hasChanges)

        model.changeAmount(to: try Amount(cents: 2_000))
        _ = await model.save()

        #expect(movements.stored == [try fixture.makeLunch(cents: 2_000)])
    }

    @Test("picking another Category and then none clears the link to a deleted one")
    func clearsDeletedCategory() async throws {
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
        let model = fixture.makeModel(
            movements: movements,
            categories: InMemoryCategoryRepository(
                categories: [fixture.transport], clock: fixture.mondayAfternoon))
        let observing = await model.open()
        defer { observing.cancel() }

        model.pick(fixture.transport)
        model.pick(nil)
        #expect(model.hasChanges)
        _ = await model.save()

        #expect(movements.stored == [try fixture.makeLunch(categoryID: nil)])
    }

    @Test("a Category picked and then deleted elsewhere gives way to the stored one")
    func dropsDeletedPick() async throws {
        let categories = InMemoryCategoryRepository(
            categories: fixture.allCategories, clock: fixture.mondayAfternoon)
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]), categories: categories)
        let observing = await model.open()
        defer { observing.cancel() }
        model.pick(fixture.transport)

        try await categories.delete(fixture.transport.id)
        await model.wait { $0.edited?.category == fixture.food }

        #expect(!model.hasChanges)
    }

    @Test("an Account picked and then deleted elsewhere gives way to the stored one")
    func dropsDeletedAccount() async throws {
        let accounts = InMemoryAccountRepository(accounts: [fixture.cashAccount, fixture.yapeAccount])
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]), accounts: accounts)
        let observing = await model.open()
        defer { observing.cancel() }
        model.pick(fixture.cashAccount.id)

        try await accounts.delete(fixture.cashAccount.id)
        await model.wait { $0.edited?.account == fixture.yapeAccount }

        #expect(!model.hasChanges)
    }
}
