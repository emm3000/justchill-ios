import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureReport

/// The worked examples of the page of a Category in `docs/product/report.md`.
struct CategoryReportTextTests {
    private let fixture: ReportFixture

    init() throws {
        fixture = try ReportFixture()
    }

    @Test("the current Month says its share and its comparison")
    func answersCurrentMonth() throws {
        let movements =
            try ReportExample.decemberSpends() + [
                try ReportExample.movement(70_000, on: "2026-11-27", in: ReportExample.food),
                try ReportExample.movement(9_000, on: "2026-11-28", in: ReportExample.food),
            ]
        let figure = FigureText(of: try fixture.categoryReport(movements), today: fixture.today)

        #expect(figure.title == "En diciembre")
        #expect(figure.money?.text.withPlainSpaces == "S/ 752.50")
        #expect(figure.detail?.withPlainSpaces == "65 % de lo que gastaste. S/ 52.50 más que hace un mes.")
    }

    @Test("with nothing in it the comparison goes without a share")
    func answersNothingSpent() throws {
        let movements = [try ReportExample.movement(33_800, on: "2026-11-27", in: ReportExample.food)]
        let report = try fixture.categoryReport(movements)
        let figure = FigureText(of: report, today: fixture.today)

        #expect(figure.money?.text.withPlainSpaces == "S/ 0.00")
        #expect(figure.detail?.withPlainSpaces == "S/ 338.00 menos que hace un mes.")
        #expect(report.nothingSpentText(today: fixture.today) == "Aún no hay gastos aquí en diciembre.")
    }

    @Test("less than one in a hundred is a share too")
    func answersSmallShare() throws {
        let report = try fixture.categoryReport(of: nil, try ReportExample.decemberSpends())

        #expect(FigureText(of: report, today: fixture.today).detail == "< 1 % de lo que gastaste.")
    }

    @Test("with neither share nor comparison there is no line")
    func hasNoLine() throws {
        let report = try fixture.categoryReport(of: nil, [])

        #expect(FigureText(of: report, today: fixture.today).detail == nil)
    }

    @Test("a closed Month is compared with the one before, and has its own empty text")
    func answersClosedMonth() throws {
        let movements = [try ReportExample.movement(5_000, on: "2026-10-10", in: ReportExample.food)]
        let report = try fixture.categoryReport(movements, month: fixture.november)
        let figure = FigureText(of: report, today: fixture.today)

        #expect(figure.title == "En noviembre")
        #expect(figure.detail?.withPlainSpaces == "S/ 50.00 menos que en octubre.")
        #expect(report.nothingSpentText(today: fixture.today) == "No hay gastos aquí en noviembre.")
    }

    @Test("open after the year ended, the Month is named with its year")
    func namesYear() throws {
        let january = try Day.fixture("2027-01-02")
        let report = try fixture.categoryReport([], today: january)

        #expect(FigureText(of: report, today: january).title == "En diciembre 2026")
        #expect(report.nothingSpentText(today: january) == "No hay gastos aquí en diciembre 2026.")
    }

    @Test(
        "a row says the day and the Account",
        arguments: [
            ("2026-12-28", "Lunes 28 · Yape"), ("2026-12-27", "Hoy · Yape"), ("2026-12-26", "Ayer · Yape"),
            ("2026-12-25", "Viernes 25 · Yape"),
        ])
    func writesSecondLine(date: String, expected: String) throws {
        let row = try row(date, with: ReportExample.yape)

        #expect(row.dayAndAccount(today: fixture.today) == expected)
    }

    @Test("a row is read in one stop, by its note or by its Category")
    func readsRow() throws {
        #expect(
            try row("2026-12-27", with: ReportExample.yape, note: "Almuerzo")
                .spokenRow(today: fixture.today).withPlainSpaces == "Almuerzo, Hoy · Yape, S/ 18.00")
        #expect(
            try row("2026-12-25", with: ReportExample.cash)
                .spokenRow(today: fixture.today).withPlainSpaces == "Comida, Viernes 25 · Efectivo, S/ 18.00")
    }

    private func row(_ date: String, with account: Account, note: String = "") throws -> ListedMovement {
        let movement = try ReportExample.movement(1_800, on: date, in: ReportExample.food, with: account, note: note)
        return try #require(try fixture.categoryReport([movement]).movements.first)
    }
}
