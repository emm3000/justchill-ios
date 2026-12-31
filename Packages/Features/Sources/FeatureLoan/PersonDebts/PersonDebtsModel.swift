import CoreDomain
import Foundation
import Observation

/// Reads what is owed with one Person, one direction at a time, and follows every change. `docs/product/debts.md`.
@Observable
public final class PersonDebtsModel {
    enum Phase: Equatable {
        case loading
        /// Outdated when a later read failed. What was read before stays.
        case loaded(LoansByDirection, isOutdated: Bool)
        case failed
    }

    private(set) var phase = Phase.loading
    /// With the name as it is shown now: another Loan can bring another spelling.
    private(set) var person: Person
    private(set) var direction: LoanDirection
    private(set) var today: Day
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// How many failed reads the person was told of. It tells one from an equal one before it.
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

    /// What "Pedirle la plata" sends. Nil with nothing to ask for, and when the debts read may be old.
    var paymentRequest: PaymentRequest? {
        guard case .loaded(let loansByDirection, isOutdated: false) = phase else { return nil }
        return loansByDirection[direction].flatMap { PaymentRequest(for: $0) }
    }

    /// Reads the debts, and every change in them, until the screen leaves.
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

    /// In place of this one, so going back still leads to Deudas.
    func showOtherDirection() {
        direction = direction.opposite
    }

    /// "Reintentar". The debts on screen stay until the answer comes.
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
        case .loaded(let loansByDirection, _):
            phase = loansByDirection.isEmpty ? .failed : .loaded(loansByDirection, isOutdated: true)
        }
    }
}
