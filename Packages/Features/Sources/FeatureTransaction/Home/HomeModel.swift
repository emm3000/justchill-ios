import CoreDomain
import Foundation
import Observation

@Observable
public final class HomeModel {
    enum Phase: Equatable {
        case loading
        case loaded(MonthLedger, isOutdated: Bool)
        case failed
    }

    struct ReadRequest: Equatable {
        let month: Month
        let attempt: Int
    }

    private(set) var phase = Phase.loading
    private(set) var today: Day
    private var chosenMonth: Month?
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

    var monthsOffered: [Month] {
        ledgerSpan?.monthsOffered(showing: month, today: today) ?? []
    }

    var offersLimit: Bool {
        guard case .loaded(let ledger, let isOutdated) = phase else { return false }
        return ledger.offersLimit(today: today, isDeclined: isLimitDeclined, isOutdated: isOutdated)
    }

    var readRequest: ReadRequest {
        ReadRequest(month: month, attempt: attempt)
    }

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

    func declineLimit() {
        limitOffer.decline()
        isLimitDeclined = true
    }

    func readAgain() {
        attempt += 1
        if phase == .failed { phase = .loading }
    }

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
