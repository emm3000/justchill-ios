import CoreDomain
import Testing

struct MonthlyLimitTests {
    @Test("whole soles from 1 to 9,999,999 can be set", arguments: [100, 150_000, 999_999_900] as [Int64])
    func accepts(cents: Int64) throws {
        let amount = try Amount(cents: cents)

        #expect(MonthlyLimit(amount)?.amount == amount)
    }

    @Test("zero, cents and more than 9,999,999 are refused", arguments: [0, 150, 1_000_000_000] as [Int64])
    func refuses(cents: Int64) throws {
        #expect(MonthlyLimit(try Amount(cents: cents)) == nil)
    }

    @Test("a stored limit loses its cents")
    func cutsCents() throws {
        #expect(MonthlyLimit(cuttingCentsOf: try Amount(cents: 180_050))?.amount.cents == 180_000)
    }

    @Test("a stored limit that cannot be set by hand is none", arguments: [0, 99, 1_000_000_000] as [Int64])
    func cutsToNothing(cents: Int64) throws {
        #expect(MonthlyLimit(cuttingCentsOf: try Amount(cents: cents)) == nil)
    }
}
