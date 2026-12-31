import CoreDomain
import Foundation
import Synchronization

public final class InMemoryMonthlyLimitRepository: MonthlyLimitRepository {
    private struct Subscriber {
        let month: Month
        let continuation: AsyncStream<Result<Amount?, DomainError>>.Continuation
    }

    private struct State {
        var changes: [MonthlyLimitChange]
        var writes: [MonthlyLimitChange] = []
        var readFailure: DomainError?
        var writeFailure: DomainError?
        let withholdsReads: Bool
        var subscribers: [UUID: Subscriber] = [:]
    }

    private let state: Mutex<State>
    private let clock: any WallClock
    private let timeZone: TimeZone
    private let writeGate: AsyncStream<Void>?

    /// With a `readFailure`, each read fails until `stopFailing()`.
    /// With a `writeFailure`, each write fails until `stopFailing()`.
    /// With `withholdsReads`, the first answer to a read never arrives.
    /// With a `writeGate`, each write waits until that stream is finished.
    public init(
        changes: [MonthlyLimitChange] = [],
        clock: any WallClock,
        timeZone: TimeZone,
        readFailure: DomainError? = nil,
        writeFailure: DomainError? = nil,
        withholdsReads: Bool = false,
        writeGate: AsyncStream<Void>? = nil
    ) {
        state = Mutex(
            State(
                changes: changes, readFailure: readFailure, writeFailure: writeFailure, withholdsReads: withholdsReads))
        self.clock = clock
        self.timeZone = timeZone
        self.writeGate = writeGate
    }

    public var stored: [MonthlyLimitChange] {
        state.withLock { $0.changes }
    }

    /// Every write that landed, in order.
    public var writes: [MonthlyLimitChange] {
        state.withLock { $0.writes }
    }

    public func stopFailing() {
        state.withLock {
            $0.readFailure = nil
            $0.writeFailure = nil
        }
    }

    /// Every read already running fails with `failure`. One asked for later works again.
    public func failReads(with failure: DomainError) {
        for subscriber in state.withLock({ Array($0.subscribers.values) }) {
            subscriber.continuation.yield(.failure(failure))
            subscriber.continuation.finish()
        }
    }

    public func limit(for month: Month) -> any AsyncSequence<Amount?, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<Amount?, DomainError>.self)
        let subscriberID = UUID()
        state.withLock { state in
            if let readFailure = state.readFailure {
                continuation.yield(.failure(readFailure))
                return
            }
            state.subscribers[subscriberID] = Subscriber(month: month, continuation: continuation)
            if !state.withholdsReads {
                continuation.yield(.success(state.changes.limit(for: month)))
            }
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    public func set(_ limit: MonthlyLimit) async throws(DomainError) {
        try await writeCurrentMonth(limit.amount)
    }

    public func removeLimit() async throws(DomainError) {
        try await writeCurrentMonth(nil)
    }

    private func writeCurrentMonth(_ amount: Amount?) async throws(DomainError) {
        let month = Day(clock.now, in: timeZone).month
        // A write of the database suspends its caller, so a test sees what happens meanwhile here too.
        await Task.yield()
        if let writeGate { for await _ in writeGate {} }
        if let failure = state.withLock({ $0.writeFailure }) { throw failure }
        let change = MonthlyLimitChange(month: month, amount: amount)
        state.withLock { state in
            state.changes.removeAll { $0.month >= month }
            state.changes.append(change)
            state.writes.append(change)
            for subscriber in state.subscribers.values {
                subscriber.continuation.yield(.success(state.changes.limit(for: subscriber.month)))
            }
        }
    }
}
