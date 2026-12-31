import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureReport

struct ReportFixture {
    static let lastMinuteOfDecemberInLima = "2027-01-01T04:59:00Z"

    let lima: TimeZone
    let decemberNoon: FixedClock
    let today: Day
    let october: Month
    let november: Month
    let december: Month

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        decemberNoon = try FixedClock("2026-12-27T17:00:00Z")
        today = try .fixture("2026-12-27")
        october = try Month(year: 2026, month: 10)
        november = try Month(year: 2026, month: 11)
        december = try Month(year: 2026, month: 12)
    }

    func makeRepository(
        _ movements: [Movement], readFailure: DomainError? = nil, withholdsReads: Bool = false
    ) -> InMemoryMonthReportRepository {
        InMemoryMonthReportRepository(
            movements: movements, categories: ReportExample.categories, accounts: ReportExample.accounts,
            readFailure: readFailure, withholdsReads: withholdsReads)
    }

    func makeModel(reports: any MonthReportRepository, clock: (any WallClock)? = nil) -> MonthReportModel {
        MonthReportModel(reports: reports, clock: clock ?? decemberNoon, timeZone: lima)
    }

    func makeCategoryModel(
        of category: CoreDomain.Category? = ReportExample.food,
        reports: any MonthReportRepository,
        clock: (any WallClock)? = nil
    ) -> CategoryReportModel {
        CategoryReportModel(
            category: category, month: december, reports: reports, clock: clock ?? decemberNoon, timeZone: lima)
    }

    func ledger(
        _ movements: [Movement], month: Month? = nil, limitChanges: [MonthlyLimitChange] = [],
        deletedAccountIDs: Set<AccountID> = []
    ) -> MonthReportLedger {
        MonthReportLedger(
            month: month ?? december, movements: movements, categories: ReportExample.categories,
            accounts: ReportExample.accounts, deletedAccountIDs: deletedAccountIDs, limitChanges: limitChanges)
    }

    func report(
        _ movements: [Movement], month: Month? = nil, limitChanges: [MonthlyLimitChange] = [],
        deletedAccountIDs: Set<AccountID> = [], today: Day? = nil
    ) throws -> MonthReport {
        let ledger = ledger(
            movements, month: month, limitChanges: limitChanges, deletedAccountIDs: deletedAccountIDs)
        return try #require(MonthReport(ledger, today: today ?? self.today))
    }

    func categoryReport(
        of category: CoreDomain.Category? = ReportExample.food, _ movements: [Movement], month: Month? = nil,
        today: Day? = nil
    ) throws -> CategoryReport {
        try #require(
            CategoryReport(of: category?.id, in: ledger(movements, month: month), today: today ?? self.today))
    }
}

enum DayChange: CaseIterable {
    case midnight, comingBack
}

extension String {
    var withPlainSpaces: String {
        replacing("\u{00A0}", with: " ")
    }
}
