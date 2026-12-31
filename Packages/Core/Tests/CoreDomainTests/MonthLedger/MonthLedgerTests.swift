import CoreDomain
import Testing

struct MonthLedgerTests {
    @Test("the Movements a MonthAnswer compares include the ones of the Month before")
    func comparesBothMonths() throws {
        let december = try spend(1_800, on: try day(2026, 12, 27))
        let november = try spend(900, on: try day(2026, 11, 27))

        let ledger = try makeLedger(listed: [december], movementsOfMonthBefore: [november])

        #expect(ledger.comparedMovements == [december, november])
    }

    @Test("a ledger answers with its own Month against the Month before")
    func answersAboutItsMonth() throws {
        let ledger = try makeLedger(
            listed: [spend(1_800, on: day(2026, 12, 27))],
            movementsOfMonthBefore: [spend(900, on: day(2026, 11, 27))]
        )

        let answer = try #require(ledger.answer(on: try day(2026, 12, 27)))

        #expect(answer.spend == (try Amount(cents: 1_800)))
        #expect(answer.sentence == .compared(.more(try Amount(cents: 900))))
    }

    @Test("a ledger with nothing noted ever has no answer")
    func hasNoAnswerWithNothingNoted() throws {
        let ledger = MonthLedger(
            month: try Month(year: 2026, month: 12), listed: [], movementsOfMonthBefore: [], span: nil,
            limitChanges: [])

        #expect(ledger.answer(on: try day(2026, 12, 27)) == nil)
    }

    @Test("a ledger answers with the limit its Month had, and not with a later one")
    func answersWithItsLimit() throws {
        let november = try Month(year: 2026, month: 11)
        let limit = try Amount(cents: 180_000)
        let ledger = MonthLedger(
            month: november, listed: [], movementsOfMonthBefore: [],
            span: LedgerSpan(first: try day(2026, 11, 27), last: try day(2026, 11, 27)),
            limitChanges: [
                MonthlyLimitChange(month: november, amount: limit),
                MonthlyLimitChange(month: november.next, amount: try Amount(cents: 200_000)),
            ])

        let answer = ledger.answer(on: try day(2026, 11, 30))

        #expect(answer?.leftToSpend == .left(limit))
    }

    private func makeLedger(listed: [Movement], movementsOfMonthBefore: [Movement]) throws -> MonthLedger {
        MonthLedger(
            month: try Month(year: 2026, month: 12),
            listed: listed.map {
                ListedMovement(
                    movement: $0,
                    category: nil,
                    account: Account(id: $0.accountID, name: "Efectivo", type: .cash)
                )
            },
            movementsOfMonthBefore: movementsOfMonthBefore,
            span: LedgerSpan(first: try day(2026, 11, 27), last: try day(2026, 12, 27)),
            limitChanges: []
        )
    }
}
