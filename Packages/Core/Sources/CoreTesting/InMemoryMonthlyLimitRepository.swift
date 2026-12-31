import CoreDomain
import Foundation
import Synchronization

public final class InMemoryMonthlyLimitRepository: MonthlyLimitRepository {
    private struct Subscriber {
        let month: Month
        let continuation: AsyncStream<Amount?>.Continuation
    }

    private struct State {
        var changes: [MonthlyLimitChange]
        var writeFailure: DomainError?
        var subscribers: [UUID: Subscriber] = [:]
    }

    private let state: Mutex<State>
    private let clock: any WallClock
    private let timeZone: TimeZone

    /// With a `writeFailure`, each write fails until `stopFailing()`.
    public init(
        changes: [MonthlyLimitChange] = [],
        clock: any WallClock,
        timeZone: TimeZone,
        writeFailure: DomainError? = nil
    ) {
        state = Mutex(State(changes: changes, writeFailure: writeFailure))
        self.clock = clock
        self.timeZone = timeZone
    }

    public var stored: [MonthlyLimitChange] {
        state.withLock { $0.changes }
    }

    public func stopFailing() {
        state.withLock { $0.writeFailure = nil }
    }

    public func limit(for month: Month) -> any AsyncSequence<Amount?, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Amount?.self)
        let subscriberID = UUID()
        state.withLock { state in
            state.subscribers[subscriberID] = Subscriber(month: month, continuation: continuation)
            continuation.yield(state.changes.limit(for: month))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
    }

    public func set(_ limit: MonthlyLimit) async throws(DomainError) {
        try await writeCurrentMonth(limit.amount)
    }

    public func removeLimit() async throws(DomainError) {
        try await writeCurrentMonth(nil)
    }

    private func writeCurrentMonth(_ amount: Amount?) async throws(DomainError) {
        // A write of the database suspends its caller, so a test sees what happens meanwhile here too.
        await Task.yield()
        if let failure = state.withLock({ $0.writeFailure }) { throw failure }
        let month = Day(clock.now, in: timeZone).month
        state.withLock { state in
            state.changes.removeAll { $0.month >= month }
            state.changes.append(MonthlyLimitChange(month: month, amount: amount))
            for subscriber in state.subscribers.values {
                subscriber.continuation.yield(state.changes.limit(for: subscriber.month))
            }
        }
    }
}
