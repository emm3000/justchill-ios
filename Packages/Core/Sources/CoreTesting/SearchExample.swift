import CoreDomain
import Foundation

/// The ledger of the worked examples in `docs/product/search.md`. It is Sunday 27 December 2026.
public enum SearchExample {
    public static let noon = Date(timeIntervalSince1970: 1_798_372_800)
    public static let today = Day(noon, in: .gmt)

    public static let transport = category("transport", "Transporte", "car", "blue")
    public static let food = category("food", "Comida", "food", "orange")
    public static let salary = category("salary", "Sueldo", "salary", "green", .income)
    /// "Viajes" was deleted, so it is not among these.
    public static let liveCategories = [transport, food, salary]
    private static let deletedTripsID = CategoryID("trips")

    public static let cash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    public static let yape = Account(id: AccountID("yape"), name: "Yape", type: .wallet)
    public static let bank = Account(id: AccountID("bank"), name: "BCP", type: .bank)
    public static let accounts = [cash, yape, bank]

    /// Each id is the number of its row in the document.
    public static func movements() throws -> [Movement] {
        [
            try movement("1", cents: 1_250, "Taxi al centro", in: transport.id, from: cash, on: "2026-12-27"),
            try movement("2", cents: 1_800, "Café con Ana", in: food.id, from: yape, on: "2026-12-22"),
            try movement("3", .income, cents: 320_000, "", in: salary.id, from: bank, on: "2026-12-03"),
            try movement("4", cents: 2_600, "taxi", in: transport.id, from: yape, on: "2026-11-06"),
            try movement("5", cents: 1_550, "Piso 18", in: nil, from: cash, on: "2026-11-05"),
            try movement("6", cents: 4_000, "Taxi y peaje", in: deletedTripsID, from: yape, on: "2025-11-06"),
        ]
    }

    public static func movement(
        _ id: String, _ type: MovementType = .spend, cents: Int64, _ note: String, in categoryID: CategoryID? = nil,
        from account: Account = cash, on occurredAt: String
    ) throws -> Movement {
        Movement(
            id: MovementID(id), type: type, amount: try Amount(cents: cents), description: note,
            occurredAt: try .fixture(occurredAt), accountID: account.id, categoryID: categoryID)
    }

    public static func repository(
        _ movements: [Movement], ledgerFailure: DomainError? = nil
    ) -> InMemoryMovementRepository {
        InMemoryMovementRepository(
            movements: movements, categories: liveCategories, accounts: accounts, ledgerFailure: ledgerFailure)
    }

    public static func listed(_ movements: [Movement]) -> [ListedMovement] {
        movements.compactMap { movement in
            accounts.first { $0.id == movement.accountID }.map { account in
                ListedMovement(
                    movement: movement, category: liveCategories.first { $0.id == movement.categoryID },
                    account: account)
            }
        }
    }

    private static func category(
        _ id: String, _ name: String, _ iconID: String, _ colorID: String, _ type: CategoryType = .spend
    ) -> CoreDomain.Category {
        CoreDomain.Category(
            id: CategoryID(id), name: name, iconID: iconID, colorID: colorID, type: type,
            createdAt: Date(timeIntervalSince1970: 0))
    }
}
