import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureTransaction

struct HomeFixture {
    let lima: TimeZone
    /// Sunday 27 Dec 2026, 12:00 in Lima.
    let decemberNoon: FixedClock
    let cashAccount = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        decemberNoon = try FixedClock("2026-12-27T17:00:00Z")
    }

    func makeModel(movements: any MovementRepository, clock: (any WallClock)? = nil) -> HomeModel {
        HomeModel(movements: movements, clock: clock ?? decemberNoon, timeZone: lima)
    }

    func makeRepository(
        _ movements: Movement..., ledgerFailure: DomainError? = nil
    ) -> InMemoryMovementRepository {
        InMemoryMovementRepository(movements: movements, accounts: [cashAccount], ledgerFailure: ledgerFailure)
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
