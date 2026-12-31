import CoreDomain
import Testing

/// The page of a Category in one Month.
struct CategoryReportTests {
    private let food = ReportFixture.food.id

    @Test("what was spent in it, its share and how much more than a month ago")
    func answersTheCategory() throws {
        var stored = ReportFixture()
        try stored.spend(70_000, "2026-11-27", in: ReportFixture.food)
        try stored.spend(9_000, "2026-11-28", in: ReportFixture.food)
        try stored.spend(75_250, "2026-12-01", in: ReportFixture.food)
        try stored.spend(40_500, "2026-12-01", in: ReportFixture.transport)

        let page = try page(of: food, in: stored)

        #expect(page.isCurrent)
        #expect(page.category?.name == "Comida")
        #expect(page.spend.cents == 75_250)
        #expect(page.share == 65)
        #expect(try page.comparison == .more(Amount(cents: 5_250)))
    }

    @Test("with nothing in it this Month, it compares zero and has no share nor rows")
    func answersAnEmptyCategory() throws {
        var stored = ReportFixture()
        try stored.spend(33_800, "2026-11-27", in: ReportFixture.food)

        let page = try page(of: food, in: stored)

        #expect(page.spend == .zero)
        #expect(try page.comparison == .less(Amount(cents: 33_800)))
        #expect(page.share == nil)
        #expect(page.movements.isEmpty)
    }

    @Test("a Category used for the first time is compared with zero, because the ledger is old")
    func comparesANewCategory() throws {
        var stored = ReportFixture()
        let pets = ReportFixture.category("pets", "Mascotas")
        stored.categories.append(pets)
        try stored.spend(100, "2026-10-01")
        try stored.spend(4_000, "2026-12-27", in: pets)

        let page = try page(of: pets.id, in: stored)

        #expect(page.share == 100)
        #expect(try page.comparison == .more(Amount(cents: 4_000)))
    }

    @Test("open after its Month ended, it is not the current one")
    func closesAfterItsMonth() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-01", in: ReportFixture.food)

        let page = try page(of: food, in: stored, today: "2027-01-02")

        #expect(!page.isCurrent)
        #expect(page.movements.count == 1)
    }

    @Test("its last Months count only its Spends, from the first Movement of the ledger, with no limit")
    func listsItsLastMonths() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-09-01", in: ReportFixture.transport)
        try stored.spend(200, "2026-11-01", in: ReportFixture.food)
        try stored.spend(300, "2026-12-01", in: ReportFixture.food)
        try stored.limit(150_000, from: 2026, 9)

        let lastMonths = try #require(try page(of: food, in: stored).lastMonths)

        #expect(lastMonths.months.map(\.month.number) == [9, 10, 11, 12])
        #expect(lastMonths.months.map(\.spend.cents) == [0, 0, 200, 300])
        #expect(lastMonths.months.map(\.limit) == [nil, nil, nil, nil])
        #expect(lastMonths.limitCaption == nil)
    }

    @Test("with nothing spent in it in any of the Months there are no last Months")
    func hidesEmptyLastMonths() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-09-01", in: ReportFixture.transport)

        #expect(try page(of: food, in: stored).lastMonths == nil)
    }

    @Test("its rows are its Spends, the latest first and on the same second by id")
    func ordersItsRows() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-25 09:00", in: ReportFixture.food, id: "older")
        try stored.spend(100, "2026-12-27 08:00", in: ReportFixture.food, id: "b")
        try stored.spend(100, "2026-12-27 20:00", in: ReportFixture.food, id: "latest")
        try stored.spend(100, "2026-12-27 08:00", in: ReportFixture.food, id: "a")
        try stored.spend(100, "2026-12-27 21:00", in: ReportFixture.transport, id: "taxi")
        try stored.spend(100, "2026-11-27", in: ReportFixture.food, id: "november")

        let page = try page(of: food, in: stored)

        #expect(page.movements.map(\.movement.id.rawValue) == ["latest", "a", "b", "older"])
    }

    @Test("Sin categoría holds the Uncategorized Spends and those of a deleted Category, in every Month")
    func gathersUncategorized() throws {
        var stored = ReportFixture()
        let gone = ReportFixture.category("gone", "Cine")
        try stored.spend(100, "2026-11-01", in: gone)
        try stored.spend(200, "2026-10-01", in: gone)
        try stored.spend(300, "2026-12-01")
        try stored.spend(900, "2026-12-01", in: ReportFixture.food)
        try stored.income(500, "2026-12-01")
        try stored.income(500, "2026-11-01")

        let page = try page(of: nil, in: stored)

        #expect(page.category == nil)
        #expect(page.spend.cents == 300)
        #expect(page.share == 25)
        #expect(page.lastMonths?.months.map(\.spend.cents) == [200, 100, 300])
        #expect(page.movements.count == 1)
    }

    @Test("a deleted Category has no page")
    func hasNoPageOfADeletedCategory() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-01", in: ReportFixture.food)
        stored.categories = []

        #expect(try CategoryReport(of: food, in: stored.ledger(2026, 12), today: stored.day("2026-12-27")) == nil)
    }

    @Test("when the last Movement of the ledger leaves, the page stays with nothing in it")
    func staysWithAnEmptyLedger() throws {
        let page = try page(of: food, in: ReportFixture())

        #expect(page.spend == .zero)
        #expect(page.share == nil)
        #expect(page.comparison == nil)
        #expect(page.lastMonths == nil)
        #expect(page.movements.isEmpty)
    }

    private func page(
        of categoryID: CategoryID?, in stored: ReportFixture, today: String = "2026-12-27"
    ) throws -> CategoryReport {
        try #require(CategoryReport(of: categoryID, in: stored.ledger(2026, 12), today: stored.day(today)))
    }
}
