import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureSettings

struct LimitsFixture {
    let lima: TimeZone
    /// 27 Dec 2026, 12:00 in Lima.
    let decemberNoon: FixedClock

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        decemberNoon = try FixedClock("2026-12-27T17:00:00Z")
    }

    func makeModel(
        accounts: InMemoryAccountRepository = InMemoryAccountRepository(accounts: []),
        categories: InMemoryCategoryRepository = CategoriesFixture().makeRepository(),
        limits: InMemoryMonthlyLimitRepository? = nil,
        clock: (any WallClock)? = nil
    ) -> SettingsModel {
        SettingsModel(
            accounts: accounts, categories: categories, limits: limits ?? makeRepository(),
            clock: clock ?? decemberNoon, timeZone: lima)
    }

    func makeRepository(
        _ changes: MonthlyLimitChange..., readFailure: DomainError? = nil
    ) -> InMemoryMonthlyLimitRepository {
        InMemoryMonthlyLimitRepository(
            changes: changes, clock: decemberNoon, timeZone: lima, readFailure: readFailure)
    }

    /// With no `cents` it was removed.
    func makeChange(cents: Int64?, year: Int = 2026, month: Int) throws -> MonthlyLimitChange {
        MonthlyLimitChange(
            month: try Month(year: year, month: month), amount: try cents.map { try Amount(cents: $0) })
    }
}
