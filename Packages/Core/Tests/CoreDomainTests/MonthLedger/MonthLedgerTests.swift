import CoreDomain
import Testing

struct MonthLedgerTests {
    @Test("the Movements a MonthAnswer compares include the ones of the Month before")
    func comparesBothMonths() throws {
        let december = try spend(1_800, on: try day(2026, 12, 27))
        let november = try spend(900, on: try day(2026, 11, 27))
        let ledger = MonthLedger(
            month: try Month(year: 2026, month: 12),
            listed: [
                ListedMovement(
                    movement: december,
                    category: nil,
                    account: Account(id: december.accountID, name: "Efectivo", type: .cash)
                )
            ],
            monthBefore: [november],
            span: LedgerSpan(first: try day(2026, 11, 27), last: try day(2026, 12, 27))
        )

        #expect(ledger.comparedMovements == [december, november])
    }
}
