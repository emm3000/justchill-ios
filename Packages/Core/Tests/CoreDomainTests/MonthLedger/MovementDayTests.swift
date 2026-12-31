import CoreDomain
import Testing

struct MovementDayTests {
    @Test("the days are listed newest first")
    func listsNewestDayFirst() throws {
        let days = [
            try listed("older", at: occurredAt(12, 25)),
            try listed("future", at: occurredAt(12, 28)),
            try listed("newer", at: occurredAt(12, 27)),
        ].days

        #expect(days.map(\.day) == [try day(2026, 12, 28), try day(2026, 12, 27), try day(2026, 12, 25)])
    }

    @Test("a day's total is its Spends only")
    func totalsTheSpends() throws {
        let days = [
            try listed("lunch", cents: 1_800, at: occurredAt(12, 27)),
            try listed("taxi", cents: 1_250, at: occurredAt(12, 27)),
            try listed("salary", .income, cents: 320_000, at: occurredAt(12, 27)),
        ].days

        #expect(days.map(\.spend) == [try Amount(cents: 3_050)])
    }

    @Test("a day with only an Income has no total")
    func hasNoTotalWithOnlyAnIncome() throws {
        let days = [try listed("salary", .income, at: occurredAt(12, 27))].days

        #expect(days.map(\.spend) == [nil])
    }

    @Test("the latest Occurred at comes first in a day")
    func ordersByLatestFirst() throws {
        let days = [
            try listed("morning", at: occurredAt(12, 27, hour: 8)),
            try listed("evening", at: occurredAt(12, 27, hour: 20)),
        ].days

        #expect(days.map(ids) == [["evening", "morning"]])
    }

    @Test("Movements on the same second are ordered by id, ascending")
    func breaksATieByID() throws {
        let days = [
            try listed("b", at: occurredAt(12, 27, hour: 8)),
            try listed("a", at: occurredAt(12, 27, hour: 8)),
        ].days

        #expect(days.map(ids) == [["a", "b"]])
    }

    private func ids(_ day: MovementDay) -> [String] {
        day.movements.map(\.movement.id.rawValue)
    }

    private func occurredAt(_ month: Int, _ day: Int, hour: Int = 12) throws -> OccurredAt {
        try OccurredAt(year: 2026, month: month, day: day, hour: hour, minute: 0, second: 0)
    }

    private func listed(
        _ id: String,
        _ type: MovementType = .spend,
        cents: Int64 = 100,
        at occurredAt: OccurredAt
    ) throws -> ListedMovement {
        ListedMovement(
            movement: Movement(
                id: MovementID(id),
                type: type,
                amount: try Amount(cents: cents),
                description: "",
                occurredAt: occurredAt,
                accountID: AccountID("cash"),
                categoryID: nil
            ),
            category: nil,
            account: Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
        )
    }
}
