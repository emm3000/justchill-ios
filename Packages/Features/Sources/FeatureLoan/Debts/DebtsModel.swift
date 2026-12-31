import CoreDomain
import Foundation
import Observation

/// Reads who owes whom, and follows every change. `docs/product/debts.md`.
@Observable
public final class DebtsModel {
    enum Phase: Equatable {
        case loading
        /// Outdated when a later read failed. What was read before stays.
        case loaded(LoanLedger, isOutdated: Bool)
        case failed
    }

    private(set) var phase = Phase.loading
    private(set) var today: Day
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// How many failed reads the person was told of. It tells one from an equal one before it.
    private(set) var failedReads = 0

    private let loans: any LoanRepository
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(loans: any LoanRepository, clock: any WallClock, timeZone: TimeZone) {
        self.loans = loans
        self.clock = clock
        self.timeZone = timeZone
        today = Day(clock.now, in: timeZone)
    }

    /// Reads the debts, and every change in them, until the screen leaves.
    func observe() async {
        do {
            for try await ledger in loans.ledger {
                phase = .loaded(ledger, isOutdated: false)
            }
        } catch {
            guard !Task.isCancelled else { return }
            showFailure()
        }
    }

    /// "Reintentar". The people on screen stay until the answer comes.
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
        failedReads += 1
        switch phase {
        case .loading, .failed: phase = .failed
        case .loaded(let ledger, _): phase = ledger.loans.isEmpty ? .failed : .loaded(ledger, isOutdated: true)
        }
    }
}
