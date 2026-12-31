import CoreDomain
import Foundation
import Observation

@Observable
public final class PersonDebtsModel {
    enum Phase: Equatable {
        case loading
        case loaded(LoansByDirection, isOutdated: Bool)
        case failed
    }

    private(set) var phase = Phase.loading
    private(set) var person: Person
    private(set) var direction: LoanDirection
    private(set) var today: Day
    private(set) var readAttempt = 1
    private(set) var failedReads = 0

    private let loans: any LoanRepository
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(
        person: Person,
        direction: LoanDirection,
        loans: any LoanRepository,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.person = person
        self.direction = direction
        self.loans = loans
        self.clock = clock
        self.timeZone = timeZone
        today = Day(clock.now, in: timeZone)
    }

    var paymentRequest: PaymentRequest? {
        guard case .loaded(let loansByDirection, isOutdated: false) = phase else { return nil }
        return loansByDirection[direction].flatMap { PaymentRequest(for: $0) }
    }

    func observe() async {
        do {
            for try await ledger in loans.ledger {
                person = ledger.person(person.key) ?? person
                phase = .loaded(LoansByDirection(with: person.key, in: ledger), isOutdated: false)
            }
        } catch {
            guard !Task.isCancelled else { return }
            showFailure()
        }
    }

    func showOtherDirection() {
        direction = direction.opposite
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
        case .loaded(let loansByDirection, _):
            phase = loansByDirection.isEmpty ? .failed : .loaded(loansByDirection, isOutdated: true)
        }
    }
}
