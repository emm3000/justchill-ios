import CoreDomain
import CoreUI
import Foundation
import Observation

/// Reads the Spends of one Category in the Month its page was opened from. `docs/product/report.md`.
@Observable
public final class CategoryReportModel {
    enum Phase: Equatable {
        case loading
        /// Outdated when a later read failed. What was read before stays.
        case loaded(MonthReportLedger, isOutdated: Bool)
        case failed
    }

    private(set) var phase = Phase.loading
    private(set) var today: Day
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// As it was last read, also after it is deleted. Nil for the Uncategorized Spends.
    private var category: CoreDomain.Category?

    private let month: Month
    private let reports: any MonthReportRepository
    private let clock: any WallClock
    private let timeZone: TimeZone

    /// `category` is nil for the Uncategorized Spends.
    public init(
        category: CoreDomain.Category?,
        month: Month,
        reports: any MonthReportRepository,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.category = category
        self.month = month
        self.reports = reports
        self.clock = clock
        self.timeZone = timeZone
        today = Day(clock.now, in: timeZone)
    }

    var name: String {
        category.nameOrNone
    }

    /// Nil when there is nothing read, or when the Category was deleted.
    var report: CategoryReport? {
        guard case .loaded(let ledger, _) = phase else { return nil }
        return CategoryReport(of: category?.id, in: ledger, today: today)
    }

    /// Reads the Month, and every change in it, until the screen leaves.
    func observe() async {
        do {
            for try await ledger in reports.ledger(for: month) {
                category = ledger.categories.first { $0.id == category?.id } ?? category
                phase = .loaded(ledger, isOutdated: false)
            }
        } catch {
            guard !Task.isCancelled else { return }
            showFailure()
        }
    }

    /// "Reintentar". What is on screen stays until the answer comes.
    func readAgain() {
        readAttempt += 1
        if phase == .failed { phase = .loading }
    }

    /// The day can change while nobody looks, and a read that failed gets another try.
    func comeBack() {
        dayChanged()
        if hasFailed { readAgain() }
    }

    func dayChanged() {
        today = Day(clock.now, in: timeZone)
    }

    private var hasFailed: Bool {
        switch phase {
        case .loading: false
        case .loaded(_, let isOutdated): isOutdated
        case .failed: true
        }
    }

    private func showFailure() {
        switch phase {
        case .loading, .failed: phase = .failed
        case .loaded(let ledger, _): phase = .loaded(ledger, isOutdated: true)
        }
    }
}
