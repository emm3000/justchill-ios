import CoreDomain
import Testing

@testable import CoreUI

/// The line of a Month, as Inicio gets it. Today is 27 December 2026 and the ledger is old, unless a test says
/// otherwise.
struct MonthLineFixture {
    let today: Day
    private let account = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)

    init() throws {
        today = try Day(year: 2026, month: 12, day: 27)
    }

    func makeSpend(cents: Int64, month: Int, day: Int) throws -> Movement {
        Movement(
            id: MovementID("\(cents) \(month)-\(day)"),
            type: .spend,
            amount: try Amount(cents: cents),
            description: "",
            occurredAt: try OccurredAt(year: 2026, month: month, day: day, hour: 12, minute: 0, second: 0),
            accountID: account.id,
            categoryID: nil
        )
    }

    func makeText(
        _ movements: [Movement], month: Int = 12, limitCents: Int64? = nil, first: Day? = nil
    ) throws -> MonthLineText {
        let month = try Month(year: 2026, month: month)
        let first = try first ?? Day(year: 2025, month: 1, day: 1)
        let ledger = MonthLedger(
            month: month,
            listed: movements.filter { $0.occurredAt.month == month }.map {
                ListedMovement(movement: $0, category: nil, account: account)
            },
            movementsOfMonthBefore: movements.filter { $0.occurredAt.month == month.previous },
            span: LedgerSpan(first: first, last: today),
            limitChanges: try limitCents.map { [MonthlyLimitChange(month: first.month, amount: try Amount(cents: $0))] }
                ?? []
        )
        return MonthLineText(
            line: try #require(ledger.line(on: today)), answer: try #require(ledger.answer(on: today)), today: today)
    }
}
