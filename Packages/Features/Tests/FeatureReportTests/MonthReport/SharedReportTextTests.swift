import CoreDomain
import CoreTesting
import Testing

@testable import FeatureReport

/// "Sharing as text" in `docs/product/report.md`, character by character.
struct SharedReportTextTests {
    private let fixture: ReportFixture

    init() throws {
        fixture = try ReportFixture()
    }

    @Test("the current Month of the document")
    func writesCurrentMonth() throws {
        let report = try fixture.report(try ReportExample.movements())

        #expect(
            SharedReportText(report).text.withPlainSpaces == """
                Resumen de diciembre 2026
                Gastaste S/ 1,157.50
                S/ 142.50 menos que hace un mes

                Entró: +S/ 3,200.00
                Salió: S/ 1,157.50

                En qué se fue:
                – Comida: S/ 752.50 (65 %)
                – Transporte: S/ 400.00 (35 %)
                – Sin categoría: S/ 5.00 (< 1 %)

                Tus últimos seis meses:
                – Julio: S/ 1,640.00
                – Agosto: S/ 1,520.00
                – Septiembre: S/ 1,710.00
                – Octubre: S/ 1,480.00
                – Noviembre: S/ 1,590.00
                – Diciembre: S/ 1,157.50

                Con qué pagaste:
                – Yape: S/ 757.50 (17 movimientos)
                – Efectivo: S/ 400.00 (1 movimiento)

                — JustChill
                """)
    }

    @Test("a closed Month with its limits, and what it says of its Income")
    func writesClosedMonth() throws {
        let movements = [
            try ReportExample.movement(148_000, on: "2026-10-10", in: ReportExample.food),
            try ReportExample.movement(159_000, on: "2026-11-10", in: ReportExample.food),
            try ReportExample.movement(320_000, as: .income, on: "2026-11-01"),
        ]
        let limit = MonthlyLimitChange(month: fixture.november, amount: try Amount(cents: 180_000))
        let report = try fixture.report(movements, month: fixture.november, limitChanges: [limit])

        #expect(
            SharedReportText(report).text.withPlainSpaces == """
                Resumen de noviembre 2026
                Gastaste en noviembre S/ 1,590.00
                S/ 110.00 más que en octubre

                Entró: +S/ 3,200.00
                Salió: S/ 1,590.00
                De cada S/ 100 que entraron, gastaste S/ 50 y te quedaron S/ 50.

                En qué se fue:
                – Comida: S/ 1,590.00 (100 %)

                Los dos meses hasta noviembre:
                – Octubre: S/ 1,480.00
                – Noviembre: S/ 1,590.00 (límite S/ 1,800)

                Con qué pagaste:
                – Efectivo: S/ 1,590.00 (1 movimiento)

                — JustChill
                """)
    }

    @Test("the current Month with nothing noted")
    func writesEmptyMonth() throws {
        let report = try fixture.report([try ReportExample.movement(10_000, on: "2026-11-10")])

        #expect(
            SharedReportText(report).text.withPlainSpaces == """
                Resumen de diciembre 2026
                Gastaste S/ 0.00
                S/ 100.00 menos que hace un mes

                Aún no hay nada en diciembre

                Tus últimos dos meses:
                – Noviembre: S/ 100.00
                – Diciembre: S/ 0.00

                — JustChill
                """)
    }

    @Test("a closed Month with nothing noted")
    func writesEmptyClosedMonth() throws {
        let movements = [
            try ReportExample.movement(10_000, as: .income, on: "2026-09-10"),
            try ReportExample.movement(10_000, on: "2026-12-10"),
        ]
        let report = try fixture.report(movements, month: fixture.november)

        #expect(
            SharedReportText(report).text.withPlainSpaces == """
                Resumen de noviembre 2026
                Gastaste en noviembre S/ 0.00
                Lo mismo que en octubre

                No anotaste nada en noviembre

                — JustChill
                """)
    }

    @Test("a young ledger has no comparison, no Income and one Month")
    func writesMonthWithNoComparison() throws {
        let report = try fixture.report([
            try ReportExample.movement(1_200, on: "2026-12-27", in: ReportExample.food, with: ReportExample.yape)
        ])

        #expect(
            SharedReportText(report).text.withPlainSpaces == """
                Resumen de diciembre 2026
                Gastaste S/ 12.00

                En qué se fue:
                – Comida: S/ 12.00 (100 %)

                Con qué pagaste:
                – Yape: S/ 12.00 (1 movimiento)

                — JustChill
                """)
    }
}
