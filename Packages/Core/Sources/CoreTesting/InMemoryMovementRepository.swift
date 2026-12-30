import CoreDomain
import Foundation
import Synchronization

public final class InMemoryMovementRepository: MovementRepository {
    private struct MonthSubscriber {
        let month: Month
        let continuation: AsyncStream<[Movement]>.Continuation
    }

    private struct SinceSubscriber {
        let start: OccurredAt
        let continuation: AsyncStream<[Movement]>.Continuation
    }

    private struct State {
        var movements: [Movement]
        var monthSubscribers: [UUID: MonthSubscriber] = [:]
        var sinceSubscribers: [UUID: SinceSubscriber] = [:]
    }

    private let state: Mutex<State>
    private let createFailure: DomainError?

    public init(movements: [Movement] = [], createFailure: DomainError? = nil) {
        state = Mutex(State(movements: movements))
        self.createFailure = createFailure
    }

    public var stored: [Movement] {
        state.withLock { (state: inout State) -> [Movement] in state.movements }
    }

    public func create(_ movement: Movement) async throws(DomainError) {
        await Task.yield()
        if let createFailure: DomainError = createFailure { throw createFailure }
        state.withLock { (state: inout State) in
            state.movements.append(movement)
            for subscriber: MonthSubscriber in state.monthSubscribers.values {
                subscriber.continuation.yield(state.movements.inMonth(subscriber.month))
            }
            for subscriber: SinceSubscriber in state.sinceSubscribers.values {
                subscriber.continuation.yield(state.movements.categorized(since: subscriber.start))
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

    public func categorizedMovements(from start: OccurredAt) -> any AsyncSequence<[Movement], DomainError> {
        let (stream, continuation): (AsyncStream<[Movement]>, AsyncStream<[Movement]>.Continuation) =
            AsyncStream.makeStream(of: [Movement].self)
        let subscriberID: UUID = UUID()
        state.withLock { (state: inout State) in
            state.sinceSubscribers[subscriberID] = SinceSubscriber(start: start, continuation: continuation)
            continuation.yield(state.movements.categorized(since: start))
        }
        continuation.onTermination = { [weak self] (_: AsyncStream<[Movement]>.Continuation.Termination) in
            self?.state.withLock { (state: inout State) in state.sinceSubscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
    }
}

extension [Movement] {
    fileprivate func inMonth(_ month: Month) -> [Movement] {
        filter { (movement: Movement) -> Bool in movement.occurredAt.month == month }
    }

    fileprivate func categorized(since start: OccurredAt) -> [Movement] {
        filter { (movement: Movement) -> Bool in movement.occurredAt >= start && movement.categoryID != nil }
    }
}
