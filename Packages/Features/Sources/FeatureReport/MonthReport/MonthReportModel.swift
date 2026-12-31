import CoreDomain
import Foundation
import Observation

/// Reads the Month that Resumen shows, which never moves by itself. `docs/product/report.md`.
@Observable
public final class MonthReportModel {
    /// What is on screen, its Month included, so that a title never stands over the figures of another Month.
    enum Phase: Equatable {
        case loading(Month)
        /// Outdated when a later read failed. What was read before stays.
        case loaded(MonthReportLedger, isOutdated: Bool)
        case failed(Month)
    }

    /// What `observe()` reads. When it changes, the screen starts `observe()` again.
    struct ReadRequest: Equatable {
        let month: Month
        let attempt: Int
    }

    private(set) var phase: Phase
    private(set) var today: Day
    /// While it is read, `phase` can still hold another Month.
    private var requestedMonth: Month
    /// Kept while a Month cannot be read, so the choice still knows what to offer.
    private var ledgerSpan: LedgerSpan?
    private var attempt = 1

    private let reports: any MonthReportRepository
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(reports: any MonthReportRepository, clock: any WallClock, timeZone: TimeZone) {
        self.reports = reports
        self.clock = clock
        self.timeZone = timeZone
        let today = Day(clock.now, in: timeZone)
        self.today = today
        requestedMonth = today.month
        phase = .loading(today.month)
    }

    /// The one on screen.
    var month: Month {
        switch phase {
        case .loading(let month), .failed(let month): month
        case .loaded(let ledger, _): ledger.month
        }
    }

    /// Nil when there are no figures to show nor to share.
    var report: MonthReport? {
        guard case .loaded(let ledger, _) = phase else { return nil }
        return MonthReport(ledger, today: today)
    }

    /// Oldest first.
    var monthsOffered: [Month] {
        if case .loaded(let ledger, _) = phase, ledger.monthLedger.span == nil { return [today.month] }
        // With no first Movement known, the Month on screen stands for it.
        let start = Day(month.start)
        let span = ledgerSpan ?? LedgerSpan(first: start, last: start)
        return span.monthsOffered(showing: month, today: today)
    }

    var readRequest: ReadRequest {
        ReadRequest(month: requestedMonth, attempt: attempt)
    }

    /// Reads the Month, and every change in it, until the screen leaves.
    func observe() async {
        let readMonth = requestedMonth
        do {
            for try await ledger in reports.ledger(for: readMonth) {
                // Another Month can be chosen before the screen stops this read.
                guard readMonth == requestedMonth else { return }
                phase = .loaded(ledger, isOutdated: false)
                ledgerSpan = ledger.monthLedger.span
            }
        } catch {
            guard !Task.isCancelled, readMonth == requestedMonth else { return }
            showFailure()
        }
    }

    /// Figures on screen stay until the ones of `chosen` are read.
    func show(_ chosen: Month) {
        guard chosen != requestedMonth else { return }
        requestedMonth = chosen
        // Going to another Month and back before the screen looks would leave the request as it was.
        attempt += 1
        switch phase {
        case .loading, .failed: phase = .loading(chosen)
        case .loaded: break
        }
    }

    /// "Reintentar". Figures on screen stay until the answer comes.
    func readAgain() {
        attempt += 1
        if case .failed(let month) = phase { phase = .loading(month) }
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
        if case .loaded(let ledger, _) = phase, ledger.month == requestedMonth, report != nil {
            phase = .loaded(ledger, isOutdated: true)
        } else {
            phase = .failed(requestedMonth)
        }
    }
}
