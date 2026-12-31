import CoreDomain
import Synchronization

/// Refuses and compares as the database does.
public final class InMemorySnapshotRepository: SnapshotRepository {
    private struct State {
        var ledger: Ledger
        var readFailure: DomainError?
        var writeFailure: DomainError?
    }

    private let state: Mutex<State>
    private let readGate: AsyncStream<Void>?
    private let writeGate: AsyncStream<Void>?

    /// With a `readFailure` or a `writeFailure`, each read or Restore fails until `stopFailing()`.
    /// With a `readGate` or a `writeGate`, each read or Restore waits until that stream is finished.
    public init(
        ledger: Ledger = .seeded,
        readFailure: DomainError? = nil,
        writeFailure: DomainError? = nil,
        readGate: AsyncStream<Void>? = nil,
        writeGate: AsyncStream<Void>? = nil
    ) {
        state = Mutex(State(ledger: ledger, readFailure: readFailure, writeFailure: writeFailure))
        self.readGate = readGate
        self.writeGate = writeGate
    }

    public var stored: Ledger {
        state.withLock { $0.ledger }
    }

    public func stopFailing() {
        state.withLock {
            $0.readFailure = nil
            $0.writeFailure = nil
        }
    }

    /// Each read from now on fails, until `stopFailing()`.
    public func failNextReads(with failure: DomainError) {
        state.withLock { $0.readFailure = failure }
    }

    /// As another screen would.
    public func changeElsewhere(_ ledger: Ledger) {
        state.withLock { $0.ledger = ledger }
    }

    public func ledger() async throws(DomainError) -> Ledger {
        await Task.yield()
        if let readGate { for await _ in readGate {} }
        return try state.withLock { state throws(DomainError) in
            if let readFailure = state.readFailure { throw readFailure }
            return state.ledger
        }
    }

    public func restore(_ ledger: Ledger, replacing shown: Ledger) async throws(DomainError) -> LedgerCounts {
        guard !Task.isCancelled else { throw DomainError.storageFailure }
        await Task.yield()
        if let writeGate { for await _ in writeGate {} }
        return try state.withLock { state throws(DomainError) in
            if let writeFailure = state.writeFailure { throw writeFailure }
            guard state.ledger.hasSameRows(as: shown) else { throw DomainError.changedSinceShown }
            state.ledger = ledger
            return ledger.counts
        }
    }
}
