import CoreDomain
import Testing

struct MonthlyLimitChangeTests {
    private let november: Month
    private let december: Month
    private let january: Month
    private let amount: Amount
    private let higherAmount: Amount

    init() throws {
        november = try Month(year: 2026, month: 11)
        december = try Month(year: 2026, month: 12)
        january = try Month(year: 2027, month: 1)
        amount = try Amount(cents: 150_000)
        higherAmount = try Amount(cents: 200_000)
    }

    @Test("a Month before the first change has no limit")
    func hasNoneBeforeTheFirstChange() {
        let changes = [MonthlyLimitChange(month: december, amount: amount)]

        #expect(changes.limit(for: november) == nil)
    }

    @Test("a change holds for the Months after it")
    func holdsForLaterMonths() {
        let changes = [MonthlyLimitChange(month: november, amount: amount)]

        #expect(changes.limit(for: january) == amount)
    }

    @Test("the latest change that is not after the Month wins, in any order")
    func takesTheLatest() {
        let changes = [
            MonthlyLimitChange(month: january, amount: nil),
            MonthlyLimitChange(month: december, amount: higherAmount),
            MonthlyLimitChange(month: november, amount: amount),
        ]

        #expect(changes.limit(for: december) == higherAmount)
    }

    @Test("a removal leaves its Month with no limit")
    func removes() {
        let changes = [
            MonthlyLimitChange(month: november, amount: amount),
            MonthlyLimitChange(month: december, amount: nil),
        ]

        #expect(changes.limit(for: january) == nil)
    }
}
