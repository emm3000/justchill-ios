import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureReport

/// The worked examples of Resumen in `docs/product/report.md` that are a text.
struct MonthReportTextTests {
    private let fixture: ReportFixture

    init() throws {
        fixture = try ReportFixture()
    }

    @Test("the current Month says what was spent and how that compares with a month ago")
    func answersCurrentMonth() throws {
        let figure = FigureText(of: try fixture.report(try ReportExample.movements()))

        #expect(figure.title == "Gastaste")
        #expect(figure.money?.text.withPlainSpaces == "S/ 1,157.50")
        #expect(figure.detail?.withPlainSpaces == "S/ 142.50 menos que hace un mes")
    }

    @Test("a closed Month says its name and the Month before")
    func answersClosedMonth() throws {
        let report = try fixture.report(try ReportExample.movements(), month: fixture.november)
        let figure = FigureText(of: report)

        #expect(figure.title == "Gastaste en noviembre")
        #expect(figure.money?.text.withPlainSpaces == "S/ 1,590.00")
        #expect(figure.detail?.withPlainSpaces == "S/ 110.00 más que en octubre")
    }

    @Test("a Month after the current one reads like a closed one, with no comparison")
    func answersLaterMonth() throws {
        let report = try fixture.report(try ReportExample.movements(), today: try .fixture("2026-11-15"))
        let figure = FigureText(of: report)

        #expect(figure.title == "Gastaste en diciembre")
        #expect(figure.detail == nil)
    }

    @Test(
        "a closed Month says what happened with what came in",
        arguments: [
            (159_000, "De cada S/ 100 que entraron, gastaste S/ 50 y te quedaron S/ 50."),
            (319_999, "De cada S/ 100 que entraron, gastaste S/ 99 y te quedaron S/ 1."),
            (1, "De cada S/ 100 que entraron, gastaste S/ 1 y te quedaron S/ 99."),
            (320_000, "Gastaste todo lo que entró."),
            (320_001, "Gastaste S/ 0.01 más de lo que entró."),
        ] as [(Int64, String)])
    func saysClosingSentence(spent: Int64, expected: String) throws {
        let movements = [
            try ReportExample.movement(320_000, as: .income, on: "2026-11-01"),
            try ReportExample.movement(spent, on: "2026-11-02"),
        ]
        let closing = try #require(try fixture.report(movements, month: fixture.november).closing)

        #expect(closing.text.withPlainSpaces == expected)
    }

    @Test("a closed Month with nothing spent kept everything")
    func saysNothingSpent() {
        #expect(
            ClosingSentence.ofEveryHundred(spent: 0, kept: 100).text.withPlainSpaces
                == "De cada S/ 100 que entraron, gastaste S/ 0 y te quedaron S/ 100.")
    }

    @Test("with nothing noted this Month the first Spend is invited")
    func invitesFirstSpend() {
        let text = EmptyReportText(fixture.december, isCurrent: true)

        #expect(text.title == "Aún no hay nada en diciembre")
        #expect(text.detail == "Con tu primer gasto del mes verás aquí en qué se va tu plata.")
    }

    @Test("with nothing noted in a closed Month another one is suggested")
    func suggestsAnotherMonth() {
        let text = EmptyReportText(fixture.november, isCurrent: false)

        #expect(text.title == "No anotaste nada en noviembre")
        #expect(text.detail == "Elige otro mes para ver en qué se fue tu plata.")
    }

    @Test("a Category is read in one stop, and less than one in a hundred is never 0 %")
    func readsCategories() throws {
        let rows = try fixture.report(try ReportExample.movements()).categories

        #expect(
            rows.map(\.spokenRow.withPlainSpaces) == [
                "Comida, 65 %, S/ 752.50", "Transporte, 35 %, S/ 400.00", "Sin categoría, < 1 %, S/ 5.00",
            ])
    }

    @Test("an Account is read in one stop, with how many Spends it paid")
    func readsAccounts() throws {
        let rows = try fixture.report(try ReportExample.movements()).accounts

        #expect(
            rows.map(\.spokenRow.withPlainSpaces) == [
                "Yape, 17 movimientos, S/ 757.50", "Efectivo, 1 movimiento, S/ 400.00",
            ])
    }

    @Test("a deleted Account keeps its name, with the generic icon")
    func marksDeletedAccount() throws {
        let report = try fixture.report(
            try ReportExample.movements(), deletedAccountIDs: [ReportExample.yape.id])

        #expect(report.accounts.map(\.account.name) == ["Yape", "Efectivo"])
        #expect(report.accounts.map(\.symbolName) == ["wallet.bifold.fill", "banknote.fill"])
    }
}
