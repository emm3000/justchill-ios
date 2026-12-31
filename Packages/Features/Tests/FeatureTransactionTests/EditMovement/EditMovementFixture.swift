import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureTransaction

/// The Movement of `docs/product/edit-movement.md`: S/ 18.00, "Almuerzo", in Comida, with Yape, on 27 December 2026.
struct EditMovementFixture {
    let lima: TimeZone
    /// Monday 28 Dec 2026, 15:00 in Lima.
    let mondayAfternoon: FixedClock
    let today: Day
    let cashAccount = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    let yapeAccount = Account(id: AccountID("yape"), name: "Yape", type: .wallet)
    let food = Category(id: "food", name: "Comida", type: .spend, order: 1)
    let transport = Category(id: "transport", name: "Transporte", type: .spend, order: 2)
    let otherSpends = Category(id: "other-spends", name: "Otros", type: .spend, order: 3)
    let salary = Category(id: "salary", name: "Sueldo", type: .income, order: 4)
    let otherIncomes = Category(id: "other-incomes", name: "Otros", type: .income, order: 5)

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        mondayAfternoon = try FixedClock("2026-12-28T20:00:00Z")
        today = try Day(year: 2026, month: 12, day: 28)
    }

    var allCategories: [CoreDomain.Category] {
        [food, transport, otherSpends, salary, otherIncomes]
    }

    func makeModel(
        movements: any MovementRepository,
        accounts: (any AccountRepository)? = nil,
        categories: (any CategoryRepository)? = nil,
        clock: (any WallClock)? = nil
    ) -> EditMovementModel {
        EditMovementModel(
            movementID: MovementID("lunch"),
            movements: movements,
            accounts: accounts ?? InMemoryAccountRepository(accounts: [cashAccount, yapeAccount]),
            categories: categories ?? InMemoryCategoryRepository(categories: allCategories, clock: mondayAfternoon),
            clock: clock ?? mondayAfternoon,
            timeZone: lima
        )
    }

    func makeLunch(
        _ type: MovementType = .spend,
        cents: Int64 = 1_800,
        note: String = "Almuerzo",
        month: Int = 12,
        day: Int = 27,
        accountID: AccountID = AccountID("yape"),
        categoryID: CategoryID? = CategoryID("food")
    ) throws -> Movement {
        Movement(
            id: MovementID("lunch"),
            type: type,
            amount: try Amount(cents: cents),
            description: note,
            occurredAt: try OccurredAt(year: 2026, month: month, day: day, hour: 13, minute: 45, second: 10),
            accountID: accountID,
            categoryID: categoryID
        )
    }
}
