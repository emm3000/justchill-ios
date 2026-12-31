import CoreDomain
import Testing

struct InterestTests {
    @Test(
        "the Total due is the Principal and its percentage, with half a cent up",
        arguments: [
            (20_000, 750, 21_500), (2, 2_500, 3), (3, 2_000, 4), (3_333, 725, 3_575), (5_000, 0, 5_000),
            (5_000, 10_000, 10_000), (1, 1_000, 1),
        ] as [(Int64, Int, Int64)])
    func worksOutTotalDue(principal: Int64, basisPoints: Int, totalDue: Int64) throws {
        let interest = try #require(Interest(basisPoints: basisPoints))

        #expect(try interest.totalDue(on: Amount(cents: principal)).cents == totalDue)
    }

    @Test("it goes from 0% to 100%")
    func hasARange() {
        #expect(Interest(basisPoints: -1) == nil)
        #expect(Interest(basisPoints: 0) != nil)
        #expect(Interest(basisPoints: 10_000) != nil)
        #expect(Interest(basisPoints: 10_001) == nil)
    }

    @Test("a copy can bring one out of range, which works out no Total due", arguments: [-1, 10_001, 2_000_000_000])
    func refusesToWorkOutOfRange(basisPoints: Int) {
        #expect(throws: DomainError.interestOutOfRange) {
            try Interest(stored: basisPoints).totalDue(on: Amount(cents: 1_000_000_000_000))
        }
    }

    @Test(
        "the percentage has no zeros at the end",
        arguments: [(750, "7.5"), (705, "7.05"), (725, "7.25"), (10_000, "100"), (5, "0.05"), (0, "0")])
    func writesPercentage(basisPoints: Int, percentage: String) throws {
        #expect(try #require(Interest(basisPoints: basisPoints)).percentage == percentage)
    }
}
