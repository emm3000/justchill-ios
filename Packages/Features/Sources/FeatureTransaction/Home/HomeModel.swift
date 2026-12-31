import CoreDomain
import Foundation
import Observation

/// Reads the current Month for Inicio. `docs/product/home.md`.
@Observable
public final class HomeModel {
    enum Phase: Equatable {
        case loading
        /// Outdated when a later read failed. What was read before stays.
        case loaded(MonthLedger, isOutdated: Bool)
        case failed
    }

    /// What `observe()` reads. When it changes, the screen starts `observe()` again.
    struct ReadRequest: Equatable {
        let month: Month
        let attempt: Int
    }

    private(set) var phase = Phase.loading
    private(set) var today: Day
    private var attempt = 1

    private let movements: any MovementRepository
    private let clock: any WallClock
    private let zone: TimeZone

    public init(movements: any MovementRepository, clock: any WallClock, zone: TimeZone) {
        self.movements = movements
        self.clock = clock
        self.zone = zone
        today = Day(clock.now, in: zone)
    }

    var month: Month {
        today.month
    }

    var readRequest: ReadRequest {
        ReadRequest(month: month, attempt: attempt)
    }

    /// Reads the Month, and every change in it, until the screen leaves.
    func observe() async {
        let requestedMonth = month
        do {
            for try await ledger in movements.ledger(for: requestedMonth) {
                // The Month can end before the screen stops this read.
                guard requestedMonth == month else { return }
                phase = .loaded(ledger, isOutdated: false)
            }
        } catch {
            guard !Task.isCancelled, requestedMonth == month else { return }
            showFailure()
        }
    }

    /// "Reintentar". With a Month on screen, it stays until the answer comes.
    func readAgain() {
        attempt += 1
        if phase == .failed { phase = .loading }
    }

    /// The day can change while nobody looks, and a read that failed gets another try.
    func comeBack() {
        updateToday()
        if hasFailed { readAgain() }
    }

    func updateToday() {
        let previousMonth = month
        today = Day(clock.now, in: zone)
        // The figures of one Month never appear under the title of another.
        if month != previousMonth { phase = .loading }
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
