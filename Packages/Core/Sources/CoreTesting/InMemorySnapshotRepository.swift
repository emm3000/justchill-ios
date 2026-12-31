import CoreDomain
import Synchronization

/// Refuses and compares as the database does.
public final class InMemorySnapshotRepository: SnapshotRepository {
    private struct State {
        var ledger: Ledger
        var readFailure: DomainError?
        var writeFailure: DomainError?
        var readGate: AsyncStream<Void>?
        var writeGate: AsyncStream<Void>?
    }

    private let state: Mutex<State>
    private let (heldReads, heldRead) = AsyncStream.makeStream(of: Void.self)

    /// With a `readFailure` or a `writeFailure`, each read or Restore fails until `stopFailing()`.
    public init(
        ledger: Ledger = .seeded,
        readFailure: DomainError? = nil,
        writeFailure: DomainError? = nil
    ) {
        state = Mutex(State(ledger: ledger, readFailure: readFailure, writeFailure: writeFailure))
    }

    public var stored: Ledger {
        state.withLock { $0.ledger }
    }

    public func failReads(with failure: DomainError) {
        state.withLock { $0.readFailure = failure }
    }

    public func failWrites(with failure: DomainError) {
        state.withLock { $0.writeFailure = failure }
    }

    /// Each read from now on waits until `gate` is finished.
    public func holdReads(until gate: AsyncStream<Void>) {
        state.withLock { $0.readGate = gate }
    }

    /// Returns once a read waits for its gate.
    public func waitForRead() async {
        for await _ in heldReads { return }
    }

    /// Each Restore from now on waits until `gate` is finished.
    public func holdWrites(until gate: AsyncStream<Void>) {
        state.withLock { $0.writeGate = gate }
    }

    public func stopFailing() {
        state.withLock {
            $0.readFailure = nil
            $0.writeFailure = nil
        }
    }

    /// As another screen would.
    public func changeElsewhere(_ ledger: Ledger) {
        state.withLock { $0.ledger = ledger }
    }

    public func ledger() async throws(DomainError) -> Ledger {
        await Task.yield()
        if let gate = state.withLock({ $0.readGate }) {
            heldRead.yield()
            for await _ in gate {}
        }
        return try state.withLock { state throws(DomainError) in
            if let readFailure = state.readFailure { throw readFailure }
            return state.ledger
        }
    }

    public func listedMovements() async throws(DomainError) -> [ListedMovement] {
        let ledger = try await ledger()
        return try ledger.movements.map { movement throws(DomainError) in
            guard let account = ledger.accounts.first(where: { $0.id == movement.accountID }) else {
                throw DomainError.storageFailure
            }
            let category = ledger.categories.first { $0.id == movement.categoryID }
            return ListedMovement(movement: movement, category: category.map(Category.init), account: account)
        }
    }

    public func restore(_ ledger: Ledger, replacing shown: Ledger) async throws(DomainError) -> LedgerCounts {
        guard !Task.isCancelled else { throw DomainError.storageFailure }
        await Task.yield()
        if let gate = state.withLock({ $0.writeGate }) { for await _ in gate {} }
        return try state.withLock { state throws(DomainError) in
            if let writeFailure = state.writeFailure { throw writeFailure }
            guard state.ledger.hasSameRows(as: shown) else { throw DomainError.changedSinceShown }
            state.ledger = ledger
            return ledger.counts
        }
    }
}

extension CoreDomain.Category {
    /// A ledger does not say when a Category was created.
    fileprivate init(_ category: LedgerCategory) {
        self.init(
            id: category.id, name: category.name, iconID: category.iconID, colorID: category.colorID,
            type: category.type, createdAt: .distantPast)
    }
}
