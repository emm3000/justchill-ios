import CoreDomain
import Foundation
import Synchronization

public final class InMemoryMovementRepository: MovementRepository {
    private struct LedgerSubscriber {
        let month: Month
        let continuation: AsyncStream<Result<MonthLedger, DomainError>>.Continuation
    }

    private struct State {
        var movements: [Movement]
        /// Those changed or deleted after they were saved.
        var touchedIDs: Set<MovementID> = []
        var addFailure: DomainError?
        var ledgerFailure: DomainError?
        var ledgerSubscribers: [UUID: LedgerSubscriber] = [:]
    }

    private let state: Mutex<State>
    private let addGate: AsyncStream<Void>?
    private let uses: [CategoryUse]
    private let lastUsed: AccountID?
    private let categories: [CoreDomain.Category]
    private let accounts: [Account]

    /// A Movement carries no save time, so what is read about past ones is given here and `add` leaves it alone.
    /// A ledger read needs the Account of each Movement among `accounts`, deleted ones too, and only the live
    /// `categories`.
    /// With a `ledgerFailure`, each ledger read fails until `stopFailing()`.
    /// With an `addGate`, `add` waits until that stream is finished.
    public init(
        movements: [Movement] = [],
        categories: [CoreDomain.Category] = [],
        accounts: [Account] = [],
        categoryUses: [CategoryUse] = [],
        lastUsedAccountID: AccountID? = nil,
        addFailure: DomainError? = nil,
        ledgerFailure: DomainError? = nil,
        addGate: AsyncStream<Void>? = nil
    ) {
        state = Mutex(State(movements: movements, addFailure: addFailure, ledgerFailure: ledgerFailure))
        uses = categoryUses
        lastUsed = lastUsedAccountID
        self.addGate = addGate
        self.categories = categories
        self.accounts = accounts
    }

    public var categoryUses: any AsyncSequence<[CategoryUse], DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: [CategoryUse].self)
        continuation.yield(uses)
        return NeverFailingSequence(stream)
    }

    public var lastUsedAccountID: any AsyncSequence<AccountID?, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: AccountID?.self)
        continuation.yield(lastUsed)
        return NeverFailingSequence(stream)
    }

    public var stored: [Movement] {
        state.withLock { $0.movements }
    }

    public func stopFailing() {
        state.withLock {
            $0.addFailure = nil
            $0.ledgerFailure = nil
        }
    }

    public func add(_ movement: Movement) async throws(DomainError) {
        await Task.yield()
        if let addGate { for await _ in addGate {} }
        if let addFailure = state.withLock({ $0.addFailure }) { throw addFailure }
        let isTouched = state.withLock { state in
            guard !state.touchedIDs.contains(movement.id) else { return true }
            if let index = state.movements.firstIndex(where: { $0.id == movement.id }) {
                state.movements[index] = movement
            } else {
                state.movements.append(movement)
            }
            sendLedgers(of: state)
            return false
        }
        if isTouched { throw DomainError.alreadyNoted }
    }

    /// As another screen would. Its save counts as touched from then on.
    public func changeElsewhere(_ movement: Movement) {
        state.withLock { state in
            guard let index = state.movements.firstIndex(where: { $0.id == movement.id }) else { return }
            state.movements[index] = movement
            state.touchedIDs.insert(movement.id)
            sendLedgers(of: state)
        }
    }

    /// As another screen would. Its save counts as touched from then on.
    public func deleteElsewhere(_ movementID: MovementID) {
        state.withLock { state in
            state.movements.removeAll { $0.id == movementID }
            state.touchedIDs.insert(movementID)
            sendLedgers(of: state)
        }
    }

    public func ledger(for month: Month) -> any AsyncSequence<MonthLedger, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<MonthLedger, DomainError>.self)
        let subscriberID = UUID()
        state.withLock { state in
            if let ledgerFailure = state.ledgerFailure {
                continuation.yield(.failure(ledgerFailure))
                return
            }
            state.ledgerSubscribers[subscriberID] = LedgerSubscriber(month: month, continuation: continuation)
            continuation.yield(.success(ledger(for: month, of: state.movements)))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.ledgerSubscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    /// Every ledger read already running fails with `failure`. One asked for later works again.
    public func failLedgerReads(with failure: DomainError) {
        let running = state.withLock { Array($0.ledgerSubscribers.values) }
        for subscriber in running {
            subscriber.continuation.yield(.failure(failure))
            subscriber.continuation.finish()
        }
    }

    /// Each ledger read asked for from now on fails, until `stopFailing()`.
    public func failNextLedgerReads(with failure: DomainError) {
        state.withLock { $0.ledgerFailure = failure }
    }

    private func sendLedgers(of state: State) {
        for subscriber in state.ledgerSubscribers.values {
            subscriber.continuation.yield(.success(ledger(for: subscriber.month, of: state.movements)))
        }
    }

    private func ledger(for month: Month, of movements: [Movement]) -> MonthLedger {
        let days = movements.map { Day($0.occurredAt) }
        var span: LedgerSpan?
        if let first = days.min(), let last = days.max() {
            span = LedgerSpan(first: first, last: last)
        }
        return MonthLedger(
            month: month,
            listed: movements.inMonth(month).map { listed($0) },
            monthBefore: movements.inMonth(month.previous),
            span: span
        )
    }

    private func listed(_ movement: Movement) -> ListedMovement {
        guard let account = accounts.first(where: { $0.id == movement.accountID }) else {
            preconditionFailure("A ledger read needs the Account of each Movement in `accounts`")
        }
        let category = categories.first { $0.id == movement.categoryID }
        return ListedMovement(movement: movement, category: category, account: account)
    }
}

extension [Movement] {
    fileprivate func inMonth(_ month: Month) -> [Movement] {
        filter { $0.occurredAt.month == month }
    }
}
