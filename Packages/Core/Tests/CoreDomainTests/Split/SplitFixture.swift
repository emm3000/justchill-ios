import CoreDomain
import CoreTesting

/// The lunch of the worked examples in `docs/product/split.md`.
enum SplitFixture {
    static func lunch(
        _ type: MovementType = .spend, cents: Int64 = 8_000, note: String = "Almuerzo",
        on occurredAt: String = "2026-12-20 13:45:00"
    ) throws -> Movement {
        Movement(
            id: MovementID("lunch"), type: type, amount: try Amount(cents: cents), description: note,
            occurredAt: try .fixture(occurredAt), accountID: AccountID("yape"), categoryID: CategoryID("food"))
    }
}
