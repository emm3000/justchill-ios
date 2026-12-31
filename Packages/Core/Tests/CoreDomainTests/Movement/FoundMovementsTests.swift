import CoreDomain
import CoreTesting
import Testing

/// The filters, the order, the sums and the most that is shown, from `docs/product/search.md`.
struct FoundMovementsTests {
    private let transport = SearchExample.transport.id
    private let food = SearchExample.food.id
    private let salary = SearchExample.salary.id

    @Test("a Movement passes with any of the chosen Categories")
    func filtersByCategory() throws {
        #expect(try find(in: [transport]).ids == ["1", "4"])
        #expect(try find(in: [transport, food]).ids == ["1", "2", "4"])
        #expect(try find(in: [food, salary]).ids == ["2", "3"])
        #expect(try find(in: [salary]).ids == ["3"])
    }

    @Test("both ends of the Amounts are included")
    func filtersByAmount() throws {
        #expect(try find(from: 1_800, to: 2_600).ids == ["2", "4"])
        #expect(try find(from: 1_550, to: 1_550).ids == ["5"])
        #expect(try find(to: 1_800).ids == ["1", "2", "5"])
        #expect(try find(to: 0).ids == [])
        #expect(try find(from: 500_000).ids == [])
    }

    @Test("a Movement passes the word, the Categories and the Amounts together")
    func filtersTogether() throws {
        #expect(try find("taxi", in: [transport]).ids == ["1", "4"])
        #expect(try find("taxi", in: [transport], from: 2_000).ids == ["4"])
        #expect(try find("18", in: [food]).ids == ["2"])
        #expect(try find("gimnasio", in: [transport], from: 1_000, to: 5_000).ids == [])
    }

    @Test("a chosen Category that was deleted leaves the filter")
    func forgetsDeletedCategory() throws {
        let found = FoundMovements(
            by: MovementFilter(word: FilterWord("taxi"), categoryIDs: [transport]),
            in: SearchExample.listed(try SearchExample.movements()).map {
                ListedMovement(movement: $0.movement, category: nil, account: $0.account)
            },
            liveCategories: [SearchExample.food])

        #expect(found.ids == ["1", "4", "6"])
        #expect(found.filter == MovementFilter(word: FilterWord("taxi")))
        #expect(found.categories.isEmpty)
    }

    @Test("Spends and Incomes are added up apart")
    func addsUp() throws {
        #expect(try find("taxi").total == .spent(try Amount(cents: 7_850)))
        #expect(try find(in: [transport]).total == .spent(try Amount(cents: 3_850)))
        #expect(try find("3,200").total == .cameIn(try Amount(cents: 320_000)))
        #expect(
            try find(in: [food, salary]).total
                == .both(spent: try Amount(cents: 1_800), cameIn: try Amount(cents: 320_000)))
        #expect(try find("gimnasio").total == nil)
    }

    @Test("the Months come latest first, each with its own total")
    func groupsByMonth() throws {
        let months = try find("taxi").months

        #expect(months.map(\.month.number) == [12, 11, 11])
        #expect(months.map(\.month.year) == [2026, 2026, 2025])
        #expect(
            months.map(\.total)
                == [
                    .spent(try Amount(cents: 1_250)), .spent(try Amount(cents: 2_600)),
                    .spent(try Amount(cents: 4_000)),
                ])
    }

    @Test("a Month with a Spend counts only what was spent, and one with none what came in")
    func totalsMonth() throws {
        #expect(try find(in: [food, salary]).months.map(\.total) == [.spent(try Amount(cents: 1_800))])
        #expect(try find(in: [salary]).months.map(\.total) == [.cameIn(try Amount(cents: 320_000))])
    }

    @Test("the latest goes first, and on the same second the id decides")
    func orders() throws {
        let found = try find(
            "x",
            among: [
                try SearchExample.movement("b", cents: 100, "x", on: "2026-12-01 08:00:00"),
                try SearchExample.movement("late", cents: 100, "x", on: "2026-12-01 20:00:00"),
                try SearchExample.movement("a", cents: 100, "x", on: "2026-12-01 08:00:00"),
            ])

        #expect(found.ids == ["late", "a", "b"])
    }

    @Test("with exactly 200 nothing is left out")
    func showsTwoHundred() throws {
        let found = try find("pollo", among: try chickens(200, on: "2026-12-01"))

        #expect(found.count == 200)
        #expect(!found.leavesOutOlder)
    }

    @Test("of 205 the 200 latest are shown and added up")
    func leavesOutOlder() throws {
        let found = try find("pollo", among: try chickens(200, on: "2026-12-01") + chickens(5, on: "2026-10-01"))

        #expect(found.count == 200)
        #expect(found.leavesOutOlder)
        #expect(found.total == .spent(try Amount(cents: 20_000)))
        #expect(found.months.map(\.leavesOutOlder) == [false])
    }

    @Test("a Month says that it was cut only when more of that same Month is left out")
    func marksCutMonth() throws {
        let latest = try chickens(198, on: "2026-12-01") + chickens(2, on: "2026-11-20")

        let sameMonth = try find("pollo", among: latest + chickens(1, on: "2026-11-05"))
        let earlierMonth = try find("pollo", among: latest + chickens(1, on: "2026-10-31"))

        #expect(sameMonth.months.map(\.leavesOutOlder) == [false, true])
        #expect(earlierMonth.months.map(\.leavesOutOlder) == [false, false])
        #expect(earlierMonth.leavesOutOlder)
    }

    @Test("an old Movement is found behind 205 later ones that do not pass")
    func looksInWholeLedger() throws {
        let later = try (1...205).map { try SearchExample.movement("t\($0)", cents: 100, "taxi", on: "2026-12-01") }

        #expect(try find("pollo", among: later + chickens(1, on: "2024-01-01")).count == 1)
    }

    @Test("ten thousand Movements are searched in a moment", .timeLimit(.minutes(1)))
    func searchesLongLedger() throws {
        let ledger = SearchExample.listed(
            try (1...10_000).map {
                try SearchExample.movement(
                    "\($0)", cents: Int64($0), "Almuerzo con Ana en el centro", in: food, on: "2026-12-01")
            })
        let filter = MovementFilter(word: FilterWord("3,200"))
        var found: FoundMovements?

        let time = ContinuousClock().measure {
            found = FoundMovements(by: filter, in: ledger, liveCategories: SearchExample.liveCategories)
        }

        print("Searched 10,000 Movements in \(time)")
        #expect(found?.count == 0)
        #expect(time < .seconds(5))
    }

    private func find(
        _ word: String = "", in categoryIDs: Set<CategoryID> = [], from lower: Int64? = nil, to upper: Int64? = nil,
        among movements: [Movement]? = nil
    ) throws -> FoundMovements {
        let amounts = AmountRange(
            from: try lower.map { try Amount(cents: $0) }, to: try upper.map { try Amount(cents: $0) })
        return FoundMovements(
            by: MovementFilter(word: FilterWord(word), categoryIDs: categoryIDs, amounts: amounts),
            in: SearchExample.listed(try movements ?? SearchExample.movements()),
            liveCategories: SearchExample.liveCategories)
    }

    private func chickens(_ count: Int, on day: String) throws -> [Movement] {
        try (0..<count).map { try SearchExample.movement("\(day) \($0)", cents: 100, "pollo", on: day) }
    }
}
