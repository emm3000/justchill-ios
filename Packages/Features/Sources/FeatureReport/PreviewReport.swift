#if DEBUG
import CoreDomain
import CoreTesting
import Foundation

/// What the previews of this module show: the worked examples of `docs/product/report.md`.
/// It is Sunday 27 December 2026.
enum PreviewReport {
    static let noon = Date(timeIntervalSince1970: 1_798_372_800)
    static let noonOfNextMonth = noon.addingTimeInterval(7 * 86_400)
    static let today = Day(noon, in: .gmt)

    static let veryLongCategory = ReportExample.category(
        "long", "Regalos, cumpleaños y todo lo que compramos para la fiesta de la abuela", iconID: "gift",
        colorID: "pink")

    static let movements = movements { try ReportExample.movements() }
    static let monthsBefore = movements { try ReportExample.monthsBefore() }
    static let onlyIncome =
        monthsBefore
        + movements { [try ReportExample.movement(320_000, as: .income, on: "2026-12-01", in: ReportExample.salary)] }
    static let longName = movements {
        [try ReportExample.movement(999_999_999, on: "2026-12-20", in: veryLongCategory, with: ReportExample.yape)]
    }
    /// Comida, with and without a note.
    static let food = movements {
        [
            try ReportExample.movement(
                1_800, on: "2026-12-27", in: ReportExample.food, with: ReportExample.yape, note: "Almuerzo"),
            try ReportExample.movement(4_200, on: "2026-12-26", in: ReportExample.food),
            try ReportExample.movement(
                69_250, on: "2026-12-25", in: ReportExample.food, note: "Cena de Navidad con toda la familia"),
        ]
    }

    static func repository(
        _ movements: [Movement] = [], hasLimits: Bool = false, readFailure: DomainError? = nil,
        withholdsReads: Bool = false
    ) -> InMemoryMonthReportRepository {
        InMemoryMonthReportRepository(
            movements: movements,
            categories: ReportExample.categories + [veryLongCategory],
            accounts: ReportExample.accounts,
            limitChanges: hasLimits ? (try? ReportExample.limitChanges()) ?? [] : [],
            readFailure: readFailure,
            withholdsReads: withholdsReads
        )
    }

    /// The figures of December.
    static func report(hasLimits: Bool) -> MonthReport? {
        MonthReport(
            MonthReportLedger(
                month: today.month, movements: movements, categories: ReportExample.categories,
                accounts: ReportExample.accounts,
                limitChanges: hasLimits ? (try? ReportExample.limitChanges()) ?? [] : []),
            today: today)
    }

    /// A fixture that cannot be made shows an empty preview.
    private static func movements(_ make: () throws -> [Movement]) -> [Movement] {
        (try? make()) ?? []
    }
}
#endif
