import CoreDomain
import Testing

/// "Months offered" in `docs/product/home.md`. Today is Sunday 27 December 2026.
struct MonthsOfferedTests {
    private let december: Month
    private let today: Day

    init() throws {
        december = try Month(year: 2026, month: 12)
        today = try day(2026, 12, 27)
    }

    @Test("every Month from the first Movement's to the current one is offered, oldest first")
    func offersEveryMonthSinceTheFirst() throws {
        let ledger = LedgerSpan(first: try day(2025, 1, 15), last: today)

        let offered = ledger.monthsOffered(showing: december, today: today)

        let months2025 = try (1...12).map { try Month(year: 2025, month: $0) }
        let months2026 = try (1...12).map { try Month(year: 2026, month: $0) }
        #expect(offered == months2025 + months2026)
    }

    @Test("a ledger that starts this Month offers only this Month")
    func offersOnlyTheCurrentMonth() throws {
        let ledger = LedgerSpan(first: try day(2026, 12, 1), last: today)

        #expect(ledger.monthsOffered(showing: december, today: today) == [december])
    }

    @Test("the current Month is offered while a closed one is shown")
    func offersTheWayBack() throws {
        let november = try Month(year: 2026, month: 11)
        let ledger = LedgerSpan(first: try day(2026, 11, 3), last: try day(2026, 11, 20))

        #expect(ledger.monthsOffered(showing: november, today: today) == [november, december])
    }

    @Test("a later Month that holds a Movement does not extend the list")
    func leavesLaterMonthOut() throws {
        let ledger = LedgerSpan(first: try day(2026, 12, 1), last: try day(2027, 2, 1))

        #expect(ledger.monthsOffered(showing: december, today: today) == [december])
    }

    @Test("a later Month that is shown is offered")
    func offersLaterMonthShown() throws {
        let january = try Month(year: 2027, month: 1)
        let ledger = LedgerSpan(first: try day(2026, 12, 1), last: try day(2027, 1, 1))

        #expect(ledger.monthsOffered(showing: january, today: today) == [december, january])
    }

    @Test("a first Movement in a later Month does not take the current one away")
    func offersCurrentMonthBeforeTheFirst() throws {
        let ledger = LedgerSpan(first: try day(2027, 1, 1), last: try day(2027, 1, 1))

        #expect(ledger.monthsOffered(showing: december, today: today) == [december])
    }

    @Test("a Month shown from before the first Movement is offered")
    func offersShownMonthBeforeTheFirst() throws {
        let november = try Month(year: 2026, month: 11)
        let ledger = LedgerSpan(first: today, last: today)

        #expect(ledger.monthsOffered(showing: november, today: today) == [november, december])
    }
}
