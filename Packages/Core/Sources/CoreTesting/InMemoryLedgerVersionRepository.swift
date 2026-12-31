import CoreDomain
import Foundation
import Synchronization

/// A ledger with nothing in it, that a test writes to by hand.
public final class InMemoryLedgerVersionRepository: LedgerVersionRepository {
    private struct State {
        var writes: Int64 = 0
        var subscribers: [UUID: AsyncStream<LedgerVersion>.Continuation] = [:]
    }

    private let state = Mutex(State())

    public init() {}

    public var versions: any AsyncSequence<LedgerVersion, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: LedgerVersion.self)
        let subscriberID = UUID()
        state.withLock { state in
            state.subscribers[subscriberID] = continuation
            continuation.yield(LedgerVersion(state.writes))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
    }

    public func write() {
        state.withLock { state in
            state.writes += 1
            for subscriber in state.subscribers.values {
                subscriber.yield(LedgerVersion(state.writes))
            }
        }
    }
}
