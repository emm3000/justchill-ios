import CoreDomain
import Testing

/// "En qué se fue": the order of the Categories and their percentages.
struct CategorySpendingTests {
    @Test("the Month of the example gives 65, 35 and less than one")
    func sharesTheExampleMonth() throws {
        var stored = ReportFixture()
        try stored.spend(75_250, "2026-12-01", in: ReportFixture.food)
        try stored.spend(40_000, "2026-12-02", in: ReportFixture.transport)
        try stored.spend(500, "2026-12-03")

        let categories = try stored.report().categories

        #expect(categories.map(\.category?.name) == ["Comida", "Transporte", nil])
        #expect(categories.map(\.spend.cents) == [75_250, 40_000, 500])
        #expect(categories.map(\.percentage) == [65, 35, 0])
    }

    @Test("what is missing from 100 on a tie goes to the one higher in the list, ordered by name")
    func givesTheRestToTheHigher() throws {
        var stored = ReportFixture()
        let house = ReportFixture.category("house", "Casa")
        let clothes = ReportFixture.category("clothes", "Ropa")
        stored.categories = [clothes, ReportFixture.food, house]
        try stored.spend(100, "2026-12-01", in: clothes)
        try stored.spend(100, "2026-12-01", in: ReportFixture.food)
        try stored.spend(100, "2026-12-01", in: house)

        let categories = try stored.report().categories

        #expect(categories.map(\.category?.name) == ["Casa", "Comida", "Ropa"])
        #expect(categories.map(\.percentage) == [34, 33, 33])
    }

    @Test(
        "what is missing from 100 goes to the largest dropped fractions",
        arguments: [
            ([500, 332, 168], [50, 33, 17]),
            ([600, 400], [60, 40]),
            ([700], [100]),
        ] as [([Int64], [Int])])
    func roundsByTheLargestFraction(cents: [Int64], percentages: [Int]) throws {
        #expect(try shares(of: cents) == percentages)
    }

    @Test("on the same Amount, case does not decide the order of the names")
    func ordersNamesIgnoringCase() throws {
        var stored = ReportFixture()
        let clothes = ReportFixture.category("clothes", "Ropa")
        let food = ReportFixture.category("food", "comida")
        stored.categories = [clothes, food]
        try stored.spend(100, "2026-12-01", in: clothes)
        try stored.spend(100, "2026-12-01", in: food)

        #expect(try stored.report().categories.map(\.category?.name) == ["comida", "Ropa"])
    }

    @Test("on the same Amount and name, the smaller id goes first")
    func ordersEqualNamesByID() throws {
        var stored = ReportFixture()
        let second = ReportFixture.category("b", "Taxi")
        let first = ReportFixture.category("a", "taxi")
        stored.categories = [second, first]
        try stored.spend(100, "2026-12-01", in: second)
        try stored.spend(100, "2026-12-01", in: first)

        #expect(try stored.report().categories.map(\.category?.id.rawValue) == ["a", "b"])
    }

    @Test("on the same Amount, the Uncategorized row is ordered as Sin categoría")
    func ordersUncategorizedByItsName() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-01", in: ReportFixture.transport)
        try stored.spend(100, "2026-12-01")
        try stored.spend(100, "2026-12-01", in: ReportFixture.food)

        #expect(try stored.report().categories.map(\.category?.name) == ["Comida", nil, "Transporte"])
    }

    @Test("the Spends of a deleted Category are one row with the Uncategorized ones")
    func joinsDeletedAndUncategorized() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-01", in: ReportFixture.category("gone", "Cine"))
        try stored.spend(200, "2026-12-02")

        let categories = try stored.report().categories

        #expect(categories.map(\.category) == [nil])
        #expect(categories.map(\.spend.cents) == [300])
    }

    @Test("an Income is in no Category row")
    func leavesIncomesOut() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-01")
        try stored.income(900, "2026-12-01")

        #expect(try stored.report().categories.map(\.spend.cents) == [100])
    }

    @Test("the percentages of any set of Amounts add up to 100")
    func addsUpToAHundred() throws {
        var numbers = SeededNumbers(seed: 80)
        for _ in 1...500 {
            let count = Int.random(in: 1...12, using: &numbers)
            let largest: Int64 = [3, 1_000, 999_999_999, 1_000_000_000_000].randomElement(using: &numbers) ?? 3
            let cents = (0..<count).map { _ in Int64.random(in: 1...largest, using: &numbers) }

            #expect(try shares(of: cents).reduce(0, +) == 100, "\(cents)")
        }
    }

    @Test("a product that does not fit in 64 bits does not stop the app")
    func sharesHugeSums() throws {
        // The largest Amount the app accepts, from a file, enough times for a sum times 100 to pass 64 bits.
        var stored = ReportFixture()
        for _ in 1...100_000 {
            try stored.spend(1_000_000_000_000, "2026-12-01", in: ReportFixture.food)
        }
        try stored.spend(1_000_000_000_000, "2026-12-01")

        #expect(try stored.report().categories.map(\.percentage) == [100, 0])
    }

    /// In the order of the list, the largest Amount first.
    private func shares(of cents: [Int64]) throws -> [Int] {
        var stored = ReportFixture()
        stored.categories = cents.indices.map { ReportFixture.category("\($0)", "\($0)") }
        for (category, amount) in zip(stored.categories, cents) {
            try stored.spend(amount, "2026-12-01", in: category)
        }
        return try stored.report().categories.map(\.percentage)
    }
}

/// SplitMix64: the same seed gives the same numbers on every run.
private struct SeededNumbers: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
