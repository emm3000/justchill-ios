import CoreDomain
import Testing

/// The table of worked examples in `docs/product/split.md`, and what holds for any Amount.
struct SplitSharesTests {
    struct Example: Sendable {
        let cents: Int64
        let people: [(name: String, cents: Int64?)]
        let others: [Int64]
        let own: Int64
        var excess: Int64?
    }

    @Test(
        "each worked example gives its Shares",
        arguments: [
            Example(
                cents: 8_000, people: [("Ana", nil), ("Beto", nil), ("Caro", nil)], others: [2_000, 2_000, 2_000],
                own: 2_000),
            Example(cents: 10_001, people: [("Ana", nil), ("Beto", nil)], others: [3_333, 3_333], own: 3_335),
            Example(
                cents: 8_000, people: [("Ana", 1_000), ("Beto", nil), ("Caro", nil)], others: [1_000, 2_333, 2_333],
                own: 2_334),
            Example(cents: 8_000, people: [("Ana", 1_000), ("Beto", 1_500)], others: [1_000, 1_500], own: 5_500),
            Example(cents: 4_500, people: [("Ana", 2_000), ("Luis", nil)], others: [2_000, 1_250], own: 1_250),
            Example(cents: 2, people: [("Ana", nil)], others: [1], own: 1),
            Example(cents: 2, people: [("Ana", nil), ("Beto", nil)], others: [0, 0], own: 2),
            Example(cents: 8_000, people: [("Ana", 8_000)], others: [8_000], own: 0),
            Example(cents: 8_000, people: [("Ana", 7_999)], others: [7_999], own: 1),
            Example(cents: 8_000, people: [("Ana", 8_000), ("Beto", nil)], others: [8_000, 0], own: 0),
            Example(cents: 8_000, people: [("Ana", 8_001), ("Beto", nil)], others: [8_001, 0], own: 0, excess: 1),
            // Caro taken out of the third one, and then "Partes iguales".
            Example(cents: 8_000, people: [("Ana", 1_000), ("Beto", nil)], others: [1_000, 3_500], own: 3_500),
            Example(cents: 8_000, people: [("Ana", nil), ("Beto", nil)], others: [2_666, 2_666], own: 2_668),
            // What is left of the lunch, split again with Dana.
            Example(cents: 2_000, people: [("Dana", nil)], others: [1_000], own: 1_000),
            Example(cents: 9_000, people: [("Ana", nil)], others: [4_500], own: 4_500),
        ])
    func dividesExample(_ example: Example) throws {
        let people = try example.people.map { try SplitPerson.fixture($0.name, cents: $0.cents) }

        let shares = SplitShares(of: try Amount(cents: example.cents), among: people)

        #expect(shares.others.map(\.person) == people.map(\.person))
        #expect(shares.others.map(\.amount.cents) == example.others)
        #expect(shares.own.cents == example.own)
        #expect(shares.excess?.cents == example.excess)
    }

    @Test("with nobody else, the whole Spend is the user's")
    func keepsWholeAlone() throws {
        #expect(SplitShares(of: try Amount(cents: 8_000), among: []).own.cents == 8_000)
    }

    @Test(
        "the Shares add up to the Amount to the cent",
        arguments: [1, 2, 3, 7, 99, 100, 101, 4_500, 8_000, 10_001, 999_999_999, Amount.largestStored.cents],
        [1, 2, 3, 6, 7, 12, 50])
    func addsUp(cents: Int64, count: Int) throws {
        let equal = try (1...count).map { try SplitPerson.fixture("Persona \($0)") }
        let withOneChanged = try [SplitPerson.fixture("Ana", cents: cents / 3)] + equal

        for people in [equal, withOneChanged] {
            let shares = SplitShares(of: try Amount(cents: cents), among: people)
            #expect(shares.others.map(\.amount.cents).reduce(shares.own.cents, +) == cents)
            #expect(shares.excess == nil)
        }
    }

    @Test("changed Shares too large to add up are more than the Spend, not less")
    func holdsHugeShares() throws {
        let people = try [SplitPerson.fixture("Ana", cents: .max), .fixture("Beto", cents: .max)]

        let shares = SplitShares(of: try Amount(cents: 8_000), among: people)

        #expect(shares.own == .zero)
        #expect(shares.excess?.cents == Int64.max - 8_000)
    }
}
