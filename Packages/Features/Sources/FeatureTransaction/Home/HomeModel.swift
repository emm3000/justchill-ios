import CoreDomain
import Foundation
import Observation

/// Reads the Month that Inicio shows, the current one until another is chosen. `docs/product/home.md`.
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
    /// Nil while Inicio follows the current Month, so midnight takes it to the next one.
    private var chosenMonth: Month?
    /// Kept while another Month is read, so the choice still knows what to offer.
    private var ledgerSpan: LedgerSpan?
    private var attempt = 1
    private var isLimitDeclined: Bool

    private let movements: any MovementRepository
    private let limitOffer: LimitOfferStore
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(
        movements: any MovementRepository,
        limitOffer: LimitOfferStore,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.movements = movements
        self.limitOffer = limitOffer
        isLimitDeclined = limitOffer.isDeclined
        self.clock = clock
        self.timeZone = timeZone
        today = Day(clock.now, in: timeZone)
    }

    var month: Month {
        chosenMonth ?? today.month
    }

    /// Oldest first. Empty until something noted is read, and then there is nothing to choose.
    var monthsOffered: [Month] {
        ledgerSpan?.monthsOffered(showing: month, today: today) ?? []
    }

    /// If the card that offers a limit is on screen.
    var offersLimit: Bool {
        guard case .loaded(let ledger, let isOutdated) = phase else { return false }
        return ledger.offersLimit(today: today, isDeclined: isLimitDeclined, isOutdated: isOutdated)
    }

    var readRequest: ReadRequest {
        ReadRequest(month: month, attempt: attempt)
    }

    /// Reads the Month, and every change in it, until the screen leaves.
    func observe() async {
        let requestedMonth = month
        do {
            for try await ledger in movements.ledger(for: requestedMonth) {
                // The Month can change before the screen stops this read.
                guard requestedMonth == month else { return }
                phase = .loaded(ledger, isOutdated: false)
                ledgerSpan = ledger.span
                // With nothing noted there is no choice of Month, so there would be no way back from a closed one.
                if ledger.span == nil { show(today.month) }
            }
        } catch {
            guard !Task.isCancelled, requestedMonth == month else { return }
            showFailure()
        }
    }

    /// After a save Inicio shows the Month of that Movement, closed or current.
    func showMonth(of saved: Movement) {
        show(saved.occurredAt.month)
    }

    func show(_ newMonth: Month) {
        guard newMonth != month else { return }
        chosenMonth = newMonth == today.month ? nil : newMonth
        phase = .loading
        // Going to another Month and back before the screen looks would leave the request as it was.
        attempt += 1
    }

    /// "Ahora no". The limit is not offered again on this phone.
    func declineLimit() {
        limitOffer.decline()
        isLimitDeclined = true
    }

    /// "Reintentar". With a Month on screen, it stays until the answer comes.
    func readAgain() {
        attempt += 1
        if phase == .failed { phase = .loading }
    }

    /// The day can change while nobody looks, and a read that failed gets another try.
    func comeBack() {
        dayChanged()
        if hasFailed { readAgain() }
    }

    func dayChanged() {
        let previousMonth = month
        today = Day(clock.now, in: timeZone)
        // A save can land in a new Month before `today` moves to it.
        if chosenMonth == today.month { chosenMonth = nil }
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
