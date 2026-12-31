import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// Creating a Category or an Account from the page. `docs/product/edit-movement.md`, "What each action does".
@Suite(.timeLimit(.minutes(1)))
struct EditMovementCreateTests {
    private let fixture: EditMovementFixture

    init() throws {
        fixture = try EditMovementFixture()
    }

    @Test("a new Category is of the type on the page, and only a name free in it is offered")
    func opensPageOfItsType() async throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(model.newName(from: "comida") == nil)
        #expect(model.newName(from: "sueldo") == "Sueldo")

        model.pick(fixture.salary)

        #expect(model.newName(from: "comida") == "Comida")
        #expect(model.newName(from: "sueldo") == nil)
        #expect(model.newCategory(named: "Mesada") == NewCategory(type: .income, name: "Mesada", amount: nil))
    }

    @Test("the Category that was created is picked and not saved, also when a read without it comes late")
    func picksCreatedCategory() async throws {
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
        let categories = InMemoryCategoryRepository(
            categories: fixture.allCategories, clock: fixture.mondayAfternoon)
        let model = fixture.makeModel(movements: movements, categories: categories)
        let observing = await model.open()
        defer { observing.cancel() }
        let allowance = Category(id: "allowance", name: "Mesada", type: .income, order: 9)

        model.pickCreated(allowance)
        #expect(model.edited?.category == allowance)
        #expect(model.edited?.movement.type == .income)
        #expect(model.canSave)
        #expect(movements.stored == [try fixture.makeLunch()])
        // The next read has another one, and not yet Mesada.
        _ = try await categories.add(CategoryDraft(name: "Viajes", iconID: "food", colorID: "red", type: .spend))
        await model.wait { model in
            model.categoryGroups(matching: "viajes").contains { !$0.categories.isEmpty }
        }

        #expect(model.edited?.category == allowance)
    }

    @Test("the Account that was added is picked and not saved, also when a read without it comes late")
    func picksAddedAccount() async throws {
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
        let accounts = InMemoryAccountRepository(accounts: [fixture.cashAccount, fixture.yapeAccount])
        let model = fixture.makeModel(movements: movements, accounts: accounts)
        let observing = await model.open()
        defer { observing.cancel() }
        let plin = Account(id: AccountID("plin"), name: "Plin", type: .wallet)

        model.pickAdded(plin)
        #expect(model.edited?.account == plin)
        #expect(model.canSave)
        #expect(movements.stored == [try fixture.makeLunch()])
        // The next read has another one, and not yet Plin.
        _ = try await accounts.add(name: "BBVA", type: .bank)
        await model.wait { $0.allAccounts.contains { $0.name == "BBVA" } }

        #expect(model.edited?.account == plin)
    }

    @Test("a created Category that is deleted afterwards gives way to the stored one")
    func dropsDeletedCategory() async throws {
        let categories = InMemoryCategoryRepository(
            categories: fixture.allCategories, clock: fixture.mondayAfternoon)
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]), categories: categories)
        let observing = await model.open()
        defer { observing.cancel() }
        let pets = try await categories.add(
            CategoryDraft(name: "Mascotas", iconID: "pets", colorID: "teal", type: .spend))
        await model.wait { $0.newName(from: "mascotas") == nil }
        model.pickCreated(pets)

        try await categories.delete(pets.id)
        await model.wait { $0.edited?.category == fixture.food }

        #expect(!model.hasChanges)
    }

    @Test("leaving without saving leaves the Movement as it was")
    func savesNothing() async throws {
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        model.pickAdded(Account(id: AccountID("plin"), name: "Plin", type: .wallet))
        #expect(model.hasChanges)
        model.forgetChanges()

        #expect(model.edited?.account == fixture.yapeAccount)
        #expect(movements.stored == [try fixture.makeLunch()])
    }
}
