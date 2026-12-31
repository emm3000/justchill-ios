import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureTransaction

struct HomeFixture {
    let lima: TimeZone
    /// Sunday 27 Dec 2026, 12:00 in Lima.
    let decemberNoon: FixedClock
    let limitOffer: LimitOfferStore
    let cashAccount = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        decemberNoon = try FixedClock("2026-12-27T17:00:00Z")
        limitOffer = LimitOfferStore(defaults: try #require(UserDefaults(suiteName: UUID().uuidString)))
    }

    func makeModel(movements: any MovementRepository, clock: (any WallClock)? = nil) -> HomeModel {
        HomeModel(movements: movements, limitOffer: limitOffer, clock: clock ?? decemberNoon, timeZone: lima)
    }

    func makeRepository(
        _ movements: Movement..., limitChanges: [MonthlyLimitChange] = [], ledgerFailure: DomainError? = nil
    ) -> InMemoryMovementRepository {
        InMemoryMovementRepository(
            movements: movements, accounts: [cashAccount], limitChanges: limitChanges, ledgerFailure: ledgerFailure)
    }

    /// With no `cents` it was removed.
    func makeLimit(cents: Int64?, year: Int = 2026, month: Int) throws -> MonthlyLimitChange {
        MonthlyLimitChange(
            month: try Month(year: year, month: month), amount: try cents.map { try Amount(cents: $0) })
    }

    func makeMovement(
        _ type: MovementType = .spend, cents: Int64, year: Int = 2026, month: Int, day: Int
    ) throws -> Movement {
        Movement(
            id: MovementID("\(type) \(cents) \(year)-\(month)-\(day)"),
            type: type,
            amount: try Amount(cents: cents),
            description: "",
            occurredAt: try OccurredAt(year: year, month: month, day: day, hour: 12, minute: 0, second: 0),
            accountID: cashAccount.id,
            categoryID: nil
        )
    }
}
