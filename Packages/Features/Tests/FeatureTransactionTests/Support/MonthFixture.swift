import CoreDomain
import CoreTesting
import FeatureTransaction
import Foundation

struct MonthFixture {
    let lima: TimeZone
    let tuesdayMorningInLima: FixedClock
    let cashAccount: AccountID = AccountID("cash")

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        tuesdayMorningInLima = try FixedClock("2026-09-22T15:00:00Z")
    }

    func makeModel(movements: any MovementRepository) -> MonthModel {
        MonthModel(movements: movements, clock: tuesdayMorningInLima, zone: lima)
    }

    func makeMovement(
        _ id: String,
        _ type: MovementType,
        cents: Int64,
        day: Int,
        hour: Int = 12,
        description: String = ""
    ) throws -> Movement {
        Movement(
            id: MovementID(id),
            MovementInsert(
                type: type,
                amount: try Amount(cents: cents),
                description: description,
                occurredAt: try OccurredAt(year: 2026, month: 9, day: day, hour: hour, minute: 0, second: 0),
                accountID: cashAccount,
                categoryID: nil
            )
        )
    }
}
