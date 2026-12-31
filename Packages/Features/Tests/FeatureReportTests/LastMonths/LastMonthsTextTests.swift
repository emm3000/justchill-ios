import CoreDomain
import CoreTesting
import Testing

@testable import FeatureReport

/// The words around the last Months.
struct LastMonthsTextTests {
    private let fixture: ReportFixture

    init() throws {
        fixture = try ReportFixture()
    }

    @Test(
        "the title says how many Months, in words",
        arguments: [
            ("2026-11-10", "Tus últimos dos meses"), ("2026-10-10", "Tus últimos tres meses"),
            ("2026-09-10", "Tus últimos cuatro meses"), ("2026-08-10", "Tus últimos cinco meses"),
            ("2026-05-10", "Tus últimos seis meses"),
        ])
    func countsMonths(firstDate: String, expected: String) throws {
        let movements = [
            try ReportExample.movement(100, as: .income, on: firstDate),
            try ReportExample.movement(100, on: "2026-12-10"),
        ]

        #expect(try #require(try fixture.report(movements).lastMonths).title(isCurrent: true) == expected)
    }

    @Test("in another Month the title says up to which")
    func namesLastMonth() throws {
        let report = try fixture.report(try ReportExample.movements(), today: try .fixture("2027-01-01"))

        #expect(try #require(report.lastMonths).title(isCurrent: false) == "Los seis meses hasta diciembre")
    }

    @Test("the limit of the Month shown is named when another was different")
    func namesLimitOfMonth() throws {
        #expect(try caption(december: 180_000) == "Límite de diciembre S/ 1,800")
    }

    @Test("a limit that never changed is said once")
    func namesOnlyLimit() throws {
        #expect(try caption(september: nil, december: 180_000) == "Límite S/ 1,800")
    }

    @Test("a closed Month says the limit it had")
    func namesLimitOfClosedMonth() throws {
        #expect(try caption(month: fixture.november, december: 180_000) == "Límite S/ 1,500")
    }

    @Test("with no limit in the Month shown the caption only explains the dots")
    func explainsDots() throws {
        #expect(try caption(december: nil) == "Límite en puntos")
    }

    @Test("with no limit in any Month there is no caption")
    func hasNoCaption() throws {
        #expect(try #require(try fixture.report(try ReportExample.movements()).lastMonths).captionText == nil)
    }

    @Test("a Month is read to the cent, with the limit it had")
    func readsMonths() throws {
        let report = try fixture.report(
            try ReportExample.movements(), limitChanges: try ReportExample.limitChanges())
        let months = try #require(report.lastMonths).months

        #expect(months.first?.spokenText.withPlainSpaces == "Julio: gastaste S/ 1,640.00")
        #expect(months.last?.spokenText.withPlainSpaces == "Diciembre: gastaste S/ 1,157.50, límite S/ 1,800")
    }

    @Test("under a bar there is the short name and whole soles")
    func writesUnderBar() throws {
        let months = try #require(try fixture.report(try ReportExample.movements()).lastMonths).months

        #expect(months.map(\.shortName) == ["Jul", "Ago", "Sep", "Oct", "Nov", "Dic"])
        #expect(months.last?.solesUnderBar == "1,158")
    }

    /// What stands beside the title. The limit of September lasts until the one of December, which may remove it.
    private func caption(
        month: Month? = nil, september: Int64? = 150_000, december: Int64?
    ) throws -> String? {
        var changes = [
            MonthlyLimitChange(month: fixture.december, amount: try december.map { try Amount(cents: $0) })
        ]
        if let september {
            changes.append(
                MonthlyLimitChange(month: try Month(year: 2026, month: 9), amount: try Amount(cents: september)))
        }
        let report = try fixture.report(try ReportExample.movements(), month: month, limitChanges: changes)
        return try #require(report.lastMonths).captionText?.withPlainSpaces
    }
}
