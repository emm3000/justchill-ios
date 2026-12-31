import CoreDomain
import Testing

func day(_ year: Int, _ month: Int, _ number: Int) throws -> Day {
    try Day(year: year, month: month, day: number)
}

func spend(_ cents: Int64, on day: Day) throws -> Movement {
    try movement(.spend, cents: cents, on: day)
}

func income(_ cents: Int64, on day: Day) throws -> Movement {
    try movement(.income, cents: cents, on: day)
}

private func movement(_ type: MovementType, cents: Int64, on day: Day) throws -> Movement {
    Movement(
        id: MovementID("\(type) \(cents) \(day)"),
        type: type,
        amount: try Amount(cents: cents),
        description: "",
        occurredAt: try OccurredAt(
            year: day.month.year, month: day.month.number, day: day.number, hour: 12, minute: 0, second: 0),
        accountID: AccountID("cash"),
        categoryID: nil
    )
}
