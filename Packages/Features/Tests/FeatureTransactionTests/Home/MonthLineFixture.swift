import CoreDomain
import Testing

@testable import FeatureTransaction

/// The line of a Month, as Inicio gets it. Today is 27 December 2026 and the ledger is old, unless a test says
/// otherwise.
struct MonthLineFixture {
    let home: HomeFixture
    let today: Day

    init() throws {
        home = try HomeFixture()
        today = try Day(year: 2026, month: 12, day: 27)
    }

    func makeText(
        _ movements: [Movement], month: Int = 12, limitCents: Int64? = nil, first: Day? = nil
    ) throws -> MonthLineText {
        let month = try Month(year: 2026, month: month)
        let first = try first ?? Day(year: 2025, month: 1, day: 1)
        let ledger = MonthLedger(
            month: month,
            listed: movements.filter { $0.occurredAt.month == month }.map {
                ListedMovement(movement: $0, category: nil, account: home.cashAccount)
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
