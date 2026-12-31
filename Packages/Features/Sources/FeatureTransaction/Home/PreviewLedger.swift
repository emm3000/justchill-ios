#if DEBUG
import CoreDomain
import CoreTesting
import Foundation

/// What the previews of Inicio show. It is Sunday 27 December 2026.
enum PreviewLedger {
    static let noon = Date(timeIntervalSince1970: 1_798_372_800)

    static let today = Day(noon, in: .gmt)

    static let food = CoreDomain.Category(
        id: CategoryID("food"), name: "Comida", iconID: "food", colorID: "orange", type: .spend, createdAt: noon)
    static let salary = CoreDomain.Category(
        id: CategoryID("salary"), name: "Sueldo", iconID: "salary", colorID: "green", type: .income, createdAt: noon)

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

    /// Holds for the current Month and the one before.
    static func limitChanges(cents: Int64?) -> [MonthlyLimitChange] {
        guard let cents else { return [] }
        return [MonthlyLimitChange(month: today.month.previous, amount: try? Amount(cents: cents))]
    }

    static var declinedLimitOffer: LimitOfferStore {
        let offer = newLimitOffer()
        offer.decline()
        return offer
    }

    /// Nobody has answered it yet.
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

    /// One Month, as a repository would read it. With no `first` the ledger began a year before.
    static func ledger(_ movements: [Movement], month: Month, first: Day?, limitCents: Int64?) -> MonthLedger {
        MonthLedger(
            month: month,
            listed:
                movements
                .filter { $0.occurredAt.month == month }
                .map { ListedMovement(movement: $0, category: nil, account: cashAccount) },
            movementsOfMonthBefore: movements.filter { $0.occurredAt.month == month.previous },
            span: LedgerSpan(first: first ?? Day(noon.addingTimeInterval(-365 * 86_400), in: .gmt), last: today),
            limitChanges: limitChanges(cents: limitCents)
        )
    }

    /// The days of the current Month, as the calendar gets them.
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
            occurredAt: OccurredAt(noon.addingTimeInterval(-daysAgo * 86_400), in: .gmt),
            accountID: cashAccount.id,
            categoryID: category?.id
        )
    }
}
#endif
