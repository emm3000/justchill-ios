import CoreDomain
import CoreUI
import Foundation
import Testing

@testable import FeatureTransaction

/// The examples of rows in `docs/product/home.md`.
struct MovementRowTextTests {
    private let food = CoreDomain.Category(
        id: CategoryID("food"), name: "Comida", iconID: "food", colorID: "orange", type: .spend,
        createdAt: Date(timeIntervalSince1970: 0))

    @Test("a note is the title, over the Category and the Account")
    func titlesByNote() throws {
        let row = try makeRow(note: "Almuerzo", category: food)

        #expect(row.title == "Almuerzo")
        #expect(row.secondLine == "Comida · Efectivo")
    }

    @Test("with no note the Category is the title, and is not repeated")
    func titlesByCategory() throws {
        let row = try makeRow(note: "", category: food)

        #expect(row.title == "Comida")
        #expect(row.secondLine == "Efectivo")
    }

    @Test("a note that is the Category's name in another case, with spaces around it, does not repeat it")
    func ignoresCaseAndSpaces() throws {
        let row = try makeRow(note: "comida ", category: food)

        #expect(row.title == "comida")
        #expect(row.secondLine == "Efectivo")
    }

    @Test("a note with no Category says so under it")
    func saysNoCategoryUnderNote() throws {
        let row = try makeRow(note: "Almuerzo", category: nil)

        #expect(row.title == "Almuerzo")
        #expect(row.secondLine == "Sin categoría · Efectivo")
    }

    @Test("with neither note nor Category the title says there is no Category")
    func titlesByNothing() throws {
        let row = try makeRow(note: " ", category: nil)

        #expect(row.title == "Sin categoría")
        #expect(row.secondLine == "Efectivo")
    }

    @Test("an Account with no name is left out")
    func leavesNamelessAccountOut() throws {
        #expect(try makeRow(note: "Almuerzo", category: food, accountName: "").secondLine == "Comida")
        #expect(try makeRow(note: "", category: food, accountName: "").secondLine == nil)
    }

    @Test("a Spend has no sign, and an Income has a plus", arguments: [(MovementType.spend, ""), (.income, "+")])
    func signsAmount(type: MovementType, sign: String) throws {
        #expect(try makeRow(type, note: "", category: nil).money.text == "\(sign)S/\u{00A0}18.00")
    }

    @Test(
        "a row is spoken whole, with its type in words",
        arguments: [(MovementType.spend, "Gasto"), (.income, "Ingreso")])
    func speaksRow(type: MovementType, word: String) throws {
        let row = try makeRow(type, note: "Almuerzo", category: food)

        #expect(row.spokenText == "Almuerzo, Comida, Efectivo, \(word) S/\u{00A0}18.00")
    }

    private func makeRow(
        _ type: MovementType = .spend, note: String, category: CoreDomain.Category?, accountName: String = "Efectivo"
    ) throws -> ListedMovement {
        ListedMovement(
            movement: Movement(
                id: MovementID("lunch"),
                type: type,
                amount: try Amount(cents: 1_800),
                description: note,
                occurredAt: try OccurredAt(year: 2026, month: 12, day: 27, hour: 12, minute: 0, second: 0),
                accountID: AccountID("cash"),
                categoryID: category?.id
            ),
            category: category,
            account: Account(id: AccountID("cash"), name: accountName, type: .cash)
        )
    }
}
