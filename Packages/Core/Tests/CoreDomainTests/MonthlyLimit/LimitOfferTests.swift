import CoreDomain
import Testing

/// "The card that offers it" in `docs/product/monthly-limit.md`: each condition hides it by itself.
struct LimitOfferTests {
    private let today: Day
    private let december: Month

    init() throws {
        today = try day(2026, 12, 27)
        december = today.month
    }

    @Test("the limit is offered when nothing speaks against it")
    func offers() {
        #expect(makeLedger().offersLimit(today: today, isDeclined: false, isOutdated: false))
    }

    @Test("the limit is not offered before the first Movement")
    func needsAMovement() {
        #expect(!makeLedger(hasMovement: false).offersLimit(today: today, isDeclined: false, isOutdated: false))
    }

    @Test("the limit is not offered in a closed Month")
    func needsTheCurrentMonth() {
        let ledger = makeLedger(month: december.previous)

        #expect(!ledger.offersLimit(today: today, isDeclined: false, isOutdated: false))
    }

    @Test("the limit is not offered again once there was one, also after it was removed", arguments: [180_000, nil])
    func needsNoChange(cents: Int64?) throws {
        let change = MonthlyLimitChange(month: december, amount: try cents.map { try Amount(cents: $0) })

        let ledger = makeLedger(limitChanges: [change])

        #expect(!ledger.offersLimit(today: today, isDeclined: false, isOutdated: false))
    }

    @Test("the limit is not offered after \"Ahora no\"")
    func staysDeclined() {
        #expect(!makeLedger().offersLimit(today: today, isDeclined: true, isOutdated: false))
    }

    @Test("the limit is not offered over a Month that could not be read again")
    func needsAFreshRead() {
        #expect(!makeLedger().offersLimit(today: today, isDeclined: false, isOutdated: true))
    }

    private func makeLedger(
        month: Month? = nil, hasMovement: Bool = true, limitChanges: [MonthlyLimitChange] = []
    ) -> MonthLedger {
        MonthLedger(
            month: month ?? december, listed: [], movementsOfMonthBefore: [],
            span: hasMovement ? LedgerSpan(first: today, last: today) : nil, limitChanges: limitChanges)
    }
}
