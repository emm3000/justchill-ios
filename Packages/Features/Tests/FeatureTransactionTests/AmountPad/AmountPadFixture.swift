import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureTransaction

struct AmountPadFixture {
    let lima: TimeZone
    /// 15 Dec 2026, 12:00 in Lima.
    let decemberNoon: FixedClock
    /// Shared by the models of one test, as by an app that closes and starts again.
    let unsavedStore = UnsavedMovementStore(file: .temporaryDirectory.appending(path: UUID().uuidString))
    let cashAccount = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    let bankAccount = Account(id: AccountID("bank"), name: "BCP", type: .bank)
    let food = Category(id: "food", name: "Comida", type: .spend, order: 1)
    let transport = Category(id: "transport", name: "Transporte", type: .spend, order: 2)
    let salary = Category(id: "salary", name: "Sueldo", type: .income, order: 3)

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        decemberNoon = try FixedClock("2026-12-15T17:00:00Z")
    }

    func makeModel(
        undone: Movement? = nil,
        accounts: (any AccountRepository)? = nil,
        categories: (any CategoryRepository)? = nil,
        movements: any MovementRepository = InMemoryMovementRepository(),
        unsavedStore: UnsavedMovementStore? = nil,
        clock: (any WallClock)? = nil
    ) -> AmountPadModel {
        AmountPadModel(
            undone: undone,
            accounts: accounts ?? InMemoryAccountRepository(accounts: [cashAccount, bankAccount]),
            categories: categories
                ?? InMemoryCategoryRepository(categories: [food, transport, salary], clock: decemberNoon),
            movements: movements,
            unsavedStore: unsavedStore ?? self.unsavedStore,
            clock: clock ?? decemberNoon,
            timeZone: lima
        )
    }
}

extension CoreDomain.Category {
    /// `order` is the second it was created in.
    init(id: String, name: String, type: CategoryType, order: Double) {
        self.init(
            id: CategoryID(id),
            name: name,
            iconID: "food",
            colorID: "orange",
            type: type,
            createdAt: Date(timeIntervalSince1970: order)
        )
    }
}
