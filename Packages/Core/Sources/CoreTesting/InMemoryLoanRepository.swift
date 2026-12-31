import CoreDomain
import Foundation
import Synchronization

public final class InMemoryLoanRepository: LoanRepository {
    private struct State {
        var loans: [LoanWithPayments]
        var deletedIDs: Set<LoanID> = []
        var writes: Int64 = 0
        var writeFailure: DomainError?
        var ledgerFailure: DomainError?
        var subscribers: [UUID: AsyncStream<Result<LoanLedger, DomainError>>.Continuation] = [:]

        var ledger: LoanLedger { LoanLedger(loans) }
        var version: LedgerVersion { LedgerVersion(writes) }

        mutating func deleteLoan(_ id: LoanID) {
            loans.removeAll { $0.loan.id == id }
            deletedIDs.insert(id)
        }

        mutating func replaceLoan(_ id: LoanID, with change: (LoanWithPayments) -> LoanWithPayments) {
            loans = loans.map { $0.loan.id == id ? change($0) : $0 }
        }

        mutating func replacePayments(of id: LoanID, with change: ([Payment]) -> [Payment]) {
            replaceLoan(id) { LoanWithPayments(loan: $0.loan, savedAt: $0.savedAt, payments: change($0.payments)) }
        }
    }

    private let state: Mutex<State>
    private let writeGate: AsyncStream<Void>?
    private let withholdsLedger: Bool
    private let clock: any WallClock
    private let timeZone: TimeZone

    /// With a `writeFailure` or a `ledgerFailure`, each write or read fails until `stopFailing()`.
    /// With a `writeGate`, each write waits until that stream is finished.
    /// With `withholdsLedger`, no read ever answers.
    public init(
        loans: [LoanWithPayments] = [],
        clock: any WallClock,
        timeZone: TimeZone,
        writeFailure: DomainError? = nil,
        ledgerFailure: DomainError? = nil,
        writeGate: AsyncStream<Void>? = nil,
        withholdsLedger: Bool = false
    ) {
        state = Mutex(State(loans: loans, writeFailure: writeFailure, ledgerFailure: ledgerFailure))
        self.clock = clock
        self.timeZone = timeZone
        self.writeGate = writeGate
        self.withholdsLedger = withholdsLedger
    }

    public var stored: LoanLedger {
        state.withLock { $0.ledger }
    }

    public func stopFailing() {
        state.withLock {
            $0.writeFailure = nil
            $0.ledgerFailure = nil
        }
    }

    /// Every ledger read already running fails with `failure`. One asked for later works again.
    public func failLedgerReads(with failure: DomainError) {
        let running = state.withLock { Array($0.subscribers.values) }
        for subscriber in running {
            subscriber.yield(.failure(failure))
            subscriber.finish()
        }
    }

    /// Each ledger read asked for from now on fails, until `stopFailing()`.
    public func failNextLedgerReads(with failure: DomainError) {
        state.withLock { $0.ledgerFailure = failure }
    }

    public var ledger: any AsyncSequence<LoanLedger, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<LoanLedger, DomainError>.self)
        guard !withholdsLedger else { return ResultSequence(stream) }
        let subscriberID = UUID()
        state.withLock { state in
            if let ledgerFailure = state.ledgerFailure {
                continuation.yield(.failure(ledgerFailure))
                return
            }
            state.subscribers[subscriberID] = continuation
            continuation.yield(.success(state.ledger))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    public func add(_ draft: LoanDraft) async throws(DomainError) -> Loan {
        let now = clock.now
        return try await write { [timeZone] state throws(DomainError) in
            if let stored = state.ledger.loan(draft.id) { return stored.loan }
            guard !state.deletedIDs.contains(draft.id) else { throw DomainError.changedSinceShown }
            let loan = try state.ledger.loan(recording: draft, now: now, in: timeZone)
            state.loans.append(LoanWithPayments(loan: loan, savedAt: now, payments: []))
            return loan
        }
    }

    public func edit(_ shown: Loan, with changes: LoanChanges) async throws(DomainError) {
        let now = clock.now
        try await write { [timeZone] state throws(DomainError) in
            let changed = try state.ledger.loan(applying: changes, to: shown, now: now, in: timeZone)
            state.replaceLoan(shown.id) { LoanWithPayments(loan: changed, savedAt: $0.savedAt, payments: $0.payments) }
        }
    }

    public func delete(_ id: LoanID) async throws(DomainError) -> DeletedLoan {
        try await write { state throws(DomainError) in
            guard let stored = state.ledger.loan(id) else { throw DomainError.changedSinceShown }
            state.deleteLoan(id)
            return DeletedLoan(loan: stored, version: state.version)
        }
    }

    public func add(_ draft: PaymentDraft, to shown: PersonLoans) async throws(DomainError) -> [Payment] {
        let now = clock.now
        return try await write { [timeZone] state throws(DomainError) in
            let payments = try state.ledger.payments(recording: draft, to: shown, now: now, in: timeZone)
            for payment in payments {
                state.replacePayments(of: payment.loanID) { $0 + [payment] }
            }
            return payments
        }
    }

    public func edit(_ shown: Payment, with changes: PaymentChanges) async throws(DomainError) {
        let now = clock.now
        try await write { [timeZone] state throws(DomainError) in
            let changed = try state.ledger.payment(applying: changes, to: shown, now: now, in: timeZone)
            state.replacePayments(of: shown.loanID) { $0.filter { $0.id != shown.id } + [changed] }
        }
    }

    public func delete(_ id: PaymentID) async throws(DomainError) -> DeletedPayment {
        try await write { state throws(DomainError) in
            for stored in state.loans {
                guard let payment = stored.payments.first(where: { $0.id == id }) else { continue }
                state.replacePayments(of: stored.loan.id) { $0.filter { $0.id != id } }
                return DeletedPayment(payment: payment, loan: stored.loan, version: state.version)
            }
            throw DomainError.changedSinceShown
        }
    }

    public func undoAdding(_ loan: Loan) async throws(DomainError) {
        try await write { state throws(DomainError) in
            try state.ledger.checkCanUndoAdding(loan)
            state.deleteLoan(loan.id)
        }
    }

    public func undoAdding(_ payments: [Payment]) async throws(DomainError) {
        try await write { state throws(DomainError) in
            try state.ledger.checkCanUndoAdding(payments)
            for payment in payments {
                state.replacePayments(of: payment.loanID) { $0.filter { $0.id != payment.id } }
            }
        }
    }

    public func undoDeleting(_ deleted: DeletedLoan) async throws(DomainError) {
        try await write(undoing: deleted.version) { state in
            state.loans.append(deleted.loan)
            state.deletedIDs.remove(deleted.loan.loan.id)
        }
    }

    public func undoDeleting(_ deleted: DeletedPayment) async throws(DomainError) {
        try await write(undoing: deleted.version) { state in
            state.replacePayments(of: deleted.loan.id) { $0 + [deleted.payment] }
        }
    }

    /// Counts the write before it runs, so that a delete hands out the version it leaves. A refused one changes nothing.
    private func write<Value: Sendable>(
        undoing version: LedgerVersion? = nil,
        _ change: @Sendable (inout State) throws(DomainError) -> Value
    ) async throws(DomainError) -> Value {
        await Task.yield()
        if let writeGate { for await _ in writeGate {} }
        return try state.withLock { state throws(DomainError) in
            if let writeFailure = state.writeFailure { throw writeFailure }
            if let version, version != state.version { throw DomainError.changedSinceShown }
            var changed = state
            changed.writes += 1
            let value = try change(&changed)
            state = changed
            for subscriber in state.subscribers.values {
                subscriber.yield(.success(state.ledger))
            }
            return value
        }
    }
}
