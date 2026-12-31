import CoreDomain
import Foundation
import Synchronization

/// A ledger with nothing in it, that a test writes to by hand.
public final class InMemoryLedgerVersionRepository: LedgerVersionRepository {
    private struct Subscriber {
        let continuation: AsyncStream<LedgerVersion>.Continuation
        var sentCount = 0
        var askedCount = 0

        /// Whoever asks for the next version is done with those before it.
        var hasFollowed: Bool { askedCount > sentCount }

        mutating func send(_ version: LedgerVersion) {
            sentCount += 1
            continuation.yield(version)
        }
    }

    private struct State {
        var writes: Int64 = 0
        var subscribers: [UUID: Subscriber] = [:]
        var waiting: [CheckedContinuation<Void, Never>] = []

        mutating func resumeWhenAllFollowed() {
            guard subscribers.values.allSatisfy(\.hasFollowed) else { return }
            for continuation in waiting { continuation.resume() }
            waiting = []
        }
    }

    private let state = Mutex(State())

    public init() {}

    public var versions: any AsyncSequence<LedgerVersion, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: LedgerVersion.self)
        let subscriberID = UUID()
        state.withLock { state in
            var subscriber = Subscriber(continuation: continuation)
            subscriber.send(LedgerVersion(state.writes))
            state.subscribers[subscriberID] = subscriber
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in
                state.subscribers[subscriberID] = nil
                state.resumeWhenAllFollowed()
            }
        }
        return AskedSequence(base: stream) { [weak self] in
            self?.state.withLock { state in
                state.subscribers[subscriberID]?.askedCount += 1
                state.resumeWhenAllFollowed()
            }
        }
    }

    public func write() {
        state.withLock { state in
            state.writes += 1
            for subscriberID in state.subscribers.keys {
                state.subscribers[subscriberID]?.send(LedgerVersion(state.writes))
            }
        }
    }

    /// Returns once everyone who follows the ledger is done with every version sent so far.
    public func waitUntilFollowed() async {
        await withCheckedContinuation { continuation in
            state.withLock { state in
                state.waiting.append(continuation)
                state.resumeWhenAllFollowed()
            }
        }
    }
}

/// Says each time that somebody asks it for the next version.
private struct AskedSequence: AsyncSequence {
    typealias Failure = DomainError

    struct AsyncIterator: AsyncIteratorProtocol {
        var base: AsyncStream<LedgerVersion>.Iterator
        let onAsked: @Sendable () -> Void

        mutating func next(isolation actor: isolated (any Actor)?) async throws(DomainError) -> LedgerVersion? {
            onAsked()
            return await base.next(isolation: actor)
        }
    }

    let base: AsyncStream<LedgerVersion>
    let onAsked: @Sendable () -> Void

    func makeAsyncIterator() -> AsyncIterator {
        AsyncIterator(base: base.makeAsyncIterator(), onAsked: onAsked)
    }
}
