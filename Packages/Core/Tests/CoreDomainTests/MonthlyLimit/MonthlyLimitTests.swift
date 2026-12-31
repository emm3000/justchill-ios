import CoreDomain
import Testing

struct MonthlyLimitTests {
    @Test("whole soles from 1 to 9,999,999 can be set", arguments: [100, 150_000, 999_999_900] as [Int64])
    func accepts(cents: Int64) throws {
        let amount = try Amount(cents: cents)

        #expect(MonthlyLimit(amount)?.amount == amount)
    }

    @Test("zero, céntimos and more than 9,999,999 are refused", arguments: [0, 150, 1_000_000_000] as [Int64])
    func refuses(cents: Int64) throws {
        #expect(MonthlyLimit(try Amount(cents: cents)) == nil)
    }
}
