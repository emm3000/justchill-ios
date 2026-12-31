import CoreDomain
import Foundation
import Synchronization

public final class InMemoryMovementRepository: MovementRepository {
    private struct LedgerSubscriber {
        let month: Month
        let continuation: AsyncStream<Result<MonthLedger, DomainError>>.Continuation
    }

    private struct FoundSubscriber {
        let filter: MovementFilter
        let continuation: AsyncStream<Result<FoundMovements, DomainError>>.Continuation
    }

    private struct MovementSubscriber {
        let movementID: MovementID
        let continuation: AsyncStream<Movement?>.Continuation
    }

    private struct State {
        var movements: [Movement]
        /// Those changed or deleted after they were saved.
        var touchedIDs: Set<MovementID> = []
        var deletedAccountIDs: Set<AccountID> = []
        var deletedCategoryIDs: Set<CategoryID> = []
        var limitChanges: [MonthlyLimitChange]
        let withholdsLedgerReads: Bool
        var splitLoans: [Loan] = []
        var writes: Int64 = 0
        var writeFailure: DomainError?
        var ledgerFailure: DomainError?
        var ledgerSubscribers: [UUID: LedgerSubscriber] = [:]
        var askedFilters: [MovementFilter] = []
        var foundSubscribers: [UUID: FoundSubscriber] = [:]
        var movementSubscribers: [UUID: MovementSubscriber] = [:]

        var version: LedgerVersion { LedgerVersion(writes) }

        func movement(_ movementID: MovementID) -> Movement? {
            movements.first { $0.id == movementID }
        }

        mutating func replace(_ movement: Movement) {
            if let index = movements.firstIndex(where: { $0.id == movement.id }) {
                movements[index] = movement
            } else {
                movements.append(movement)
            }
            touchedIDs.insert(movement.id)
            writes += 1
        }

        mutating func remove(_ movementID: MovementID) {
            movements.removeAll { $0.id == movementID }
            touchedIDs.insert(movementID)
            writes += 1
        }
    }

    private let state: Mutex<State>
    private let writeGate: AsyncStream<Void>?
    private let uses: [CategoryUse]
    private let lastUsed: AccountID?
    private let categories: [CoreDomain.Category]
    private let accounts: [Account]

    /// A Movement carries no save time, so what is read about past ones is given here and `add` leaves it alone.
    /// A ledger read needs the Account of each Movement among `accounts`, deleted ones too, and only the live
    /// `categories`.
    /// With a `ledgerFailure`, each read of a Month or of what a Filter finds fails until `stopFailing()`.
    /// With a `writeFailure`, each write fails until `stopFailing()`.
    /// `limitChanges` come with each read of a Month.
    /// With `withholdsLedgerReads`, the first answer to a read of a Month never arrives.
    /// With a `writeGate`, each write waits until that stream is finished.
    public init(
        movements: [Movement] = [],
        categories: [CoreDomain.Category] = [],
        accounts: [Account] = [],
        categoryUses: [CategoryUse] = [],
        lastUsedAccountID: AccountID? = nil,
        limitChanges: [MonthlyLimitChange] = [],
        writeFailure: DomainError? = nil,
        ledgerFailure: DomainError? = nil,
        withholdsLedgerReads: Bool = false,
        writeGate: AsyncStream<Void>? = nil
    ) {
        state = Mutex(
            State(
                movements: movements, limitChanges: limitChanges, withholdsLedgerReads: withholdsLedgerReads,
                writeFailure: writeFailure, ledgerFailure: ledgerFailure))
        uses = categoryUses
        lastUsed = lastUsedAccountID
        self.writeGate = writeGate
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

    /// The Loans that each Split wrote, in order. No Person is known here, so each keeps the name given.
    public var splitLoans: [Loan] {
        state.withLock { $0.splitLoans }
    }

    /// Every Filter that was read, in order, those that failed too.
    public var askedFilters: [MovementFilter] {
        state.withLock { $0.askedFilters }
    }

    public func stopFailing() {
        state.withLock {
            $0.writeFailure = nil
            $0.ledgerFailure = nil
        }
    }

    public func add(_ movement: Movement) async throws(DomainError) {
        try await waitToWrite()
        let isTouched = state.withLock { state in
            guard !state.touchedIDs.contains(movement.id) else { return true }
            if let index = state.movements.firstIndex(where: { $0.id == movement.id }) {
                state.movements[index] = movement
            } else {
                state.movements.append(movement)
            }
            state.writes += 1
            send(state)
            return false
        }
        if isTouched { throw DomainError.alreadyNoted }
    }

    /// As another screen would, a deleted one that comes back included. Its save counts as touched from then on.
    public func changeElsewhere(_ movement: Movement) {
        state.withLock { state in
            state.replace(movement)
            send(state)
        }
    }

    /// As another screen would. Its save counts as touched from then on.
    public func deleteElsewhere(_ movementID: MovementID) {
        state.withLock { state in
            state.remove(movementID)
            send(state)
        }
    }

    /// As the pages of the Accounts would.
    public func deleteElsewhere(_ accountID: AccountID) {
        state.withLock { state in
            state.deletedAccountIDs.insert(accountID)
            state.writes += 1
        }
    }

    /// As the pages of the Categories would.
    public func deleteElsewhere(_ categoryID: CategoryID) {
        state.withLock { state in
            state.deletedCategoryIDs.insert(categoryID)
            state.writes += 1
            send(state)
        }
    }

    /// As the pad of the limit or a Restore would.
    public func changeElsewhere(_ limitChanges: [MonthlyLimitChange]) {
        state.withLock { state in
            state.limitChanges = limitChanges
            state.writes += 1
            send(state)
        }
    }

    public func save(_ change: MovementChange, to movementID: MovementID, today: Day) async throws(DomainError) {
        try await waitToWrite()
        try state.withLock { state throws(DomainError) in
            guard let stored = state.movement(movementID) else { throw DomainError.movementNotFound }
            let change = change.differing(from: stored)
            guard !change.isEmpty else { return }
            state.replace(try Movement(saving: change, over: stored, today: today))
            send(state)
        }
    }

    public func delete(_ movementID: MovementID) async throws(DomainError) -> DeletedMovement {
        try await waitToWrite()
        return try state.withLock { state throws(DomainError) in
            guard let stored = state.movement(movementID) else { throw DomainError.movementNotFound }
            state.remove(movementID)
            send(state)
            return DeletedMovement(movement: stored, version: state.version)
        }
    }

    public func undoAdding(_ movement: Movement) async throws(DomainError) {
        try await waitToWrite()
        try state.withLock { state throws(DomainError) in
            guard state.movement(movement.id) == movement, !state.touchedIDs.contains(movement.id),
                !state.deletedAccountIDs.contains(movement.accountID),
                !(movement.categoryID.map { state.deletedCategoryIDs.contains($0) } ?? false)
            else { throw DomainError.changedSinceShown }
            state.remove(movement.id)
            send(state)
        }
    }

    public func undoDeleting(_ deleted: DeletedMovement) async throws(DomainError) {
        try await waitToWrite()
        try state.withLock { state throws(DomainError) in
            guard deleted.version == state.version else { throw DomainError.changedSinceShown }
            state.replace(deleted.movement)
            send(state)
        }
    }

    public func split(
        _ shown: Movement, into people: [SplitPerson], today: Day
    ) async throws(DomainError) -> Split {
        try await waitToWrite()
        return try state.withLock { state throws(DomainError) in
            guard let stored = state.movement(shown.id) else { throw DomainError.movementNotFound }
            let split = try Split(
                saving: people, of: shown, over: stored, knownIn: LoanLedger([]), today: today)
            let category = liveCategories(of: state).first { $0.id == stored.categoryID }
            state.replace(split.spend)
            state.splitLoans += split.loans(categoryName: category?.name)
            send(state)
            return split
        }
    }

    public func movement(_ movementID: MovementID) -> any AsyncSequence<Movement?, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Movement?.self)
        let subscriberID = UUID()
        state.withLock { state in
            state.movementSubscribers[subscriberID] = MovementSubscriber(
                movementID: movementID, continuation: continuation)
            continuation.yield(state.movement(movementID))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.movementSubscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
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
            if !state.withholdsLedgerReads {
                continuation.yield(.success(ledger(for: month, of: state)))
            }
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.ledgerSubscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    public func found(by filter: MovementFilter) -> any AsyncSequence<FoundMovements, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<FoundMovements, DomainError>.self)
        let subscriberID = UUID()
        state.withLock { state in
            state.askedFilters.append(filter)
            if let ledgerFailure = state.ledgerFailure {
                continuation.yield(.failure(ledgerFailure))
                return
            }
            state.foundSubscribers[subscriberID] = FoundSubscriber(filter: filter, continuation: continuation)
            continuation.yield(.success(found(by: filter, of: state)))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.foundSubscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    /// Every read already running, of a Month or of what a Filter finds, fails with `failure`. One asked for later
    /// works again.
    public func failLedgerReads(with failure: DomainError) {
        let (ledgers, founds) = state.withLock {
            (Array($0.ledgerSubscribers.values), Array($0.foundSubscribers.values))
        }
        for subscriber in ledgers {
            subscriber.continuation.yield(.failure(failure))
            subscriber.continuation.finish()
        }
        for subscriber in founds {
            subscriber.continuation.yield(.failure(failure))
            subscriber.continuation.finish()
        }
    }

    /// Each read of a Month or of what a Filter finds, asked for from now on, fails, until `stopFailing()`.
    public func failNextLedgerReads(with failure: DomainError) {
        state.withLock { $0.ledgerFailure = failure }
    }

    private func waitToWrite() async throws(DomainError) {
        await Task.yield()
        if let writeGate { for await _ in writeGate {} }
        if let writeFailure = state.withLock({ $0.writeFailure }) { throw writeFailure }
    }

    private func send(_ state: State) {
        for subscriber in state.movementSubscribers.values {
            subscriber.continuation.yield(state.movement(subscriber.movementID))
        }
        for subscriber in state.ledgerSubscribers.values {
            subscriber.continuation.yield(.success(ledger(for: subscriber.month, of: state)))
        }
        for subscriber in state.foundSubscribers.values {
            subscriber.continuation.yield(.success(found(by: subscriber.filter, of: state)))
        }
    }

    private func liveCategories(of state: State) -> [CoreDomain.Category] {
        categories.filter { !state.deletedCategoryIDs.contains($0.id) }
    }

    private func found(by filter: MovementFilter, of state: State) -> FoundMovements {
        FoundMovements(
            by: filter, in: state.movements.map { listed($0, of: state) }, liveCategories: liveCategories(of: state))
    }

    private func ledger(for month: Month, of state: State) -> MonthLedger {
        let movements = state.movements
        let days = movements.map { Day($0.occurredAt) }
        var span: LedgerSpan?
        if let first = days.min(), let last = days.max() {
            span = LedgerSpan(first: first, last: last)
        }
        return MonthLedger(
            month: month,
            listed: movements.inMonth(month).map { listed($0, of: state) },
            movementsOfMonthBefore: movements.inMonth(month.previous),
            span: span,
            limitChanges: state.limitChanges
        )
    }

    private func listed(_ movement: Movement, of state: State) -> ListedMovement {
        guard let account = accounts.first(where: { $0.id == movement.accountID }) else {
            preconditionFailure("A ledger read needs the Account of each Movement in `accounts`")
        }
        let category = liveCategories(of: state).first { $0.id == movement.categoryID }
        return ListedMovement(movement: movement, category: category, account: account)
    }
}

extension [Movement] {
    fileprivate func inMonth(_ month: Month) -> [Movement] {
        filter { $0.occurredAt.month == month }
    }
}
