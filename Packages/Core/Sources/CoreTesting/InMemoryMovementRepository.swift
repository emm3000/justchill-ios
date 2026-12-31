import CoreDomain
import Foundation
import Synchronization

public final class InMemoryMovementRepository: MovementRepository {
    private struct MonthSubscriber {
        let month: Month
        let continuation: AsyncStream<[Movement]>.Continuation
    }

    private struct State {
        var movements: [Movement]
        var addFailure: DomainError?
        var monthSubscribers: [UUID: MonthSubscriber] = [:]
    }

    private let state: Mutex<State>
    private let addGate: AsyncStream<Void>?
    private let uses: [CategoryUse]
    private let lastUsed: AccountID?

    /// A Movement carries no save time, so what is read about past ones is given here and `add` leaves it alone.
    /// With an `addGate`, `add` waits until that stream is finished.
    public init(
        movements: [Movement] = [],
        categoryUses: [CategoryUse] = [],
        lastUsedAccountID: AccountID? = nil,
        addFailure: DomainError? = nil,
        addGate: AsyncStream<Void>? = nil
    ) {
        state = Mutex(State(movements: movements, addFailure: addFailure))
        uses = categoryUses
        lastUsed = lastUsedAccountID
        self.addGate = addGate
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
        state.withLock { (state: inout State) -> [Movement] in state.movements }
    }

    public func stopFailing() {
        state.withLock { $0.addFailure = nil }
    }

    public func add(_ movement: Movement) async throws(DomainError) {
        await Task.yield()
        if let addGate { for await _ in addGate {} }
        if let addFailure = state.withLock({ $0.addFailure }) { throw addFailure }
        state.withLock { (state: inout State) in
            guard !state.movements.contains(where: { $0.id == movement.id }) else { return }
            state.movements.append(movement)
            for subscriber: MonthSubscriber in state.monthSubscribers.values {
                subscriber.continuation.yield(state.movements.inMonth(subscriber.month))
            }
        }
    }

    public func movements(in month: Month) -> any AsyncSequence<[Movement], DomainError> {
        let (stream, continuation): (AsyncStream<[Movement]>, AsyncStream<[Movement]>.Continuation) =
            AsyncStream.makeStream(of: [Movement].self)
        let subscriberID: UUID = UUID()
        state.withLock { (state: inout State) in
            state.monthSubscribers[subscriberID] = MonthSubscriber(month: month, continuation: continuation)
            continuation.yield(state.movements.inMonth(month))
        }
        continuation.onTermination = { [weak self] (_: AsyncStream<[Movement]>.Continuation.Termination) in
            self?.state.withLock { (state: inout State) in state.monthSubscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
    }
}

extension [Movement] {
    fileprivate func inMonth(_ month: Month) -> [Movement] {
        filter { (movement: Movement) -> Bool in movement.occurredAt.month == month }
    }
}
