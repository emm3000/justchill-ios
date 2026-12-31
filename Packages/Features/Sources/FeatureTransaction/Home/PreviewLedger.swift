#if DEBUG
import CoreDomain
import CoreTesting
import Foundation

enum PreviewLedger {
    static let december27Noon = Date(timeIntervalSince1970: 1_798_372_800)

    static let today = Day(december27Noon, in: .gmt)

    static let food = CoreDomain.Category(
        id: CategoryID("food"), name: "Comida", iconID: "food", colorID: "orange", type: .spend,
        createdAt: december27Noon)
    static let salary = CoreDomain.Category(
        id: CategoryID("salary"), name: "Sueldo", iconID: "salary", colorID: "green", type: .income,
        createdAt: december27Noon)

    static let cashAccount = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)

    static let spends = [
        movement("Almuerzo", cents: 1_800, daysAgo: 0, in: food),
        movement("", cents: 1_250, daysAgo: 0, in: nil),
        movement("", cents: 4_200, daysAgo: 1, in: food),
        movement("Regalo para la abuela y su torta de cumpleaños", cents: 15_000, daysAgo: 2, in: nil),
        movement("Mercado", cents: 9_000, daysAgo: 40, in: food),
    ]
    static let withIncome = spends + [movement("", .income, cents: 320_000, daysAgo: 1, in: salary)]
    static let longAmounts = [
        movement("Departamento", cents: 999_999_999, daysAgo: 0, in: food),
        movement("", .income, cents: 999_999_999, daysAgo: 1, in: salary),
    ]
    static let onlyMonthBefore = [movement("Mercado", cents: 9_000, daysAgo: 40, in: food)]

    static func limitChanges(cents: Int64?) -> [MonthlyLimitChange] {
        guard let cents else { return [] }
        return [MonthlyLimitChange(month: today.month.previous, amount: try? Amount(cents: cents))]
    }

    static var declinedLimitOffer: LimitOfferStore {
        let offer = newLimitOffer()
        offer.decline()
        return offer
    }

    static func newLimitOffer() -> LimitOfferStore {
        LimitOfferStore(defaults: UserDefaults(suiteName: UUID().uuidString) ?? .standard)
    }

    static func repository(
        _ movements: [Movement], limitCents: Int64? = nil, ledgerFailure: DomainError? = nil,
        withholdsLedgerReads: Bool = false
    ) -> InMemoryMovementRepository {
        InMemoryMovementRepository(
            movements: movements,
            categories: [food, salary],
            accounts: [cashAccount],
            limitChanges: limitChanges(cents: limitCents),
            ledgerFailure: ledgerFailure,
            withholdsLedgerReads: withholdsLedgerReads
        )
    }

    static func days(of movements: [Movement]) -> [MovementDay] {
        movements
            .filter { $0.occurredAt.month == today.month }
            .map { ListedMovement(movement: $0, category: nil, account: cashAccount) }
            .days
    }

    private static func movement(
        _ note: String, _ type: MovementType = .spend, cents: Int64, daysAgo: Double, in category: CoreDomain.Category?
    ) -> Movement {
        Movement(
            id: MovementID("\(note) \(cents) \(daysAgo)"),
            type: type,
            amount: (try? Amount(cents: cents)) ?? .zero,
            description: note,
            occurredAt: OccurredAt(december27Noon.addingTimeInterval(-daysAgo * 86_400), in: .gmt),
            accountID: cashAccount.id,
            categoryID: category?.id
        )
    }
}
#endif
