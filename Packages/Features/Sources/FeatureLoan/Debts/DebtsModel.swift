import CoreDomain
import Foundation
import Observation

@Observable
public final class DebtsModel {
    enum Phase: Equatable {
        case loading
        case loaded(LoanLedger, isOutdated: Bool)
        case failed
    }

    private(set) var phase = Phase.loading
    private(set) var today: Day
    private(set) var readAttempt = 1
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

    func readAgain() {
        readAttempt += 1
        if phase == .failed { phase = .loading }
    }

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
