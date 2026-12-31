import CoreDomain
import Foundation
import Synchronization

public final class InMemoryCategoryRepository: CategoryRepository {
    private struct State {
        var categories: [CoreDomain.Category]
        var movementCounts: [CategoryID: Int]
        let uncategorizedSpends: Int
        var writeFailure: DomainError?
        var readFailure: DomainError?
        var subscribers: [UUID: AsyncStream<Result<[CoreDomain.Category], DomainError>>.Continuation] = [:]
        var listSubscribers: [UUID: AsyncStream<Result<CategoryList, DomainError>>.Continuation] = [:]

        var list: CategoryList {
            let counted = categories.map {
                CountedCategory(category: $0, movements: movementCounts[$0.id, default: 0])
            }
            return CategoryList(categories: counted.inListOrder(), uncategorizedSpends: uncategorizedSpends)
        }

        func sendToSubscribers() {
            for subscriber in subscribers.values {
                subscriber.yield(.success(categories))
            }
            for subscriber in listSubscribers.values {
                subscriber.yield(.success(list))
            }
        }
    }

    private let state: Mutex<State>
    private let clock: any WallClock
    private let writeGate: AsyncStream<Void>?
    private let withholdsReads: Bool

    /// `movementCounts` holds the live Movements of each Category that has any. `clock` dates what is added.
    /// With a `writeFailure` or a `readFailure`, each write or read fails until `stopFailing()`.
    /// With a `writeGate`, each write waits until that stream is finished.
    /// With `withholdsReads`, no read ever answers.
    public init(
        categories: [CoreDomain.Category],
        clock: any WallClock,
        movementCounts: [CategoryID: Int] = [:],
        uncategorizedSpends: Int = 0,
        writeFailure: DomainError? = nil,
        readFailure: DomainError? = nil,
        writeGate: AsyncStream<Void>? = nil,
        withholdsReads: Bool = false
    ) {
        state = Mutex(
            State(
                categories: categories, movementCounts: movementCounts, uncategorizedSpends: uncategorizedSpends,
                writeFailure: writeFailure, readFailure: readFailure))
        self.clock = clock
        self.writeGate = writeGate
        self.withholdsReads = withholdsReads
    }

    public var stored: [CoreDomain.Category] {
        state.withLock { $0.categories }
    }

    public func stopFailing() {
        state.withLock {
            $0.writeFailure = nil
            $0.readFailure = nil
        }
    }

    /// Every read already running fails with `failure`. One asked for later works again.
    public func failReads(with failure: DomainError) {
        let (running, listRunning) = state.withLock {
            (Array($0.subscribers.values), Array($0.listSubscribers.values))
        }
        for subscriber in running {
            subscriber.yield(.failure(failure))
            subscriber.finish()
        }
        for subscriber in listRunning {
            subscriber.yield(.failure(failure))
            subscriber.finish()
        }
    }

    /// As when Movements are noted or deleted elsewhere.
    public func changeMovementCount(of id: CategoryID, to count: Int) {
        state.withLock { state in
            state.movementCounts[id] = count
            state.sendToSubscribers()
        }
    }

    public var categories: any AsyncSequence<[CoreDomain.Category], DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<[CoreDomain.Category], DomainError>.self)
        guard !withholdsReads else { return ResultSequence(stream) }
        let subscriberID = UUID()
        state.withLock { state in
            if let readFailure = state.readFailure {
                continuation.yield(.failure(readFailure))
                return
            }
            state.subscribers[subscriberID] = continuation
            continuation.yield(.success(state.categories))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    public var list: any AsyncSequence<CategoryList, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<CategoryList, DomainError>.self)
        guard !withholdsReads else { return ResultSequence(stream) }
        let subscriberID = UUID()
        state.withLock { state in
            if let readFailure = state.readFailure {
                continuation.yield(.failure(readFailure))
                return
            }
            state.listSubscribers[subscriberID] = continuation
            continuation.yield(.success(state.list))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.listSubscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    public func add(_ draft: CategoryDraft) async throws(DomainError) -> CoreDomain.Category {
        let now = clock.now
        return try await write { categories throws(DomainError) in
            let category = CoreDomain.Category(
                id: CategoryID(UUID().uuidString),
                name: try categories.name(draft.name, for: nil, type: draft.type),
                iconID: draft.iconID, colorID: draft.colorID, type: draft.type, createdAt: now)
            categories.append(category)
            return category
        }
    }

    public func edit(_ id: CategoryID, with changes: CategoryChanges) async throws(DomainError) {
        try await write { categories throws(DomainError) in
            guard let index = categories.firstIndex(where: { $0.id == id }) else { throw DomainError.categoryGone }
            let stored = categories[index]
            var name = stored.name
            if let typed = changes.name {
                name = try categories.name(typed, for: id, type: stored.type)
            }
            categories[index] = CoreDomain.Category(
                id: id, name: name, iconID: changes.iconID ?? stored.iconID,
                colorID: changes.colorID ?? stored.colorID, type: stored.type, createdAt: stored.createdAt)
        }
    }

    public func delete(_ id: CategoryID) async throws(DomainError) {
        try await write { categories throws(DomainError) in
            guard categories.contains(where: { $0.id == id }) else { throw DomainError.categoryGone }
            categories.removeAll { $0.id == id }
        }
    }

    private func write<Value: Sendable>(
        _ change: @Sendable (inout [CoreDomain.Category]) throws(DomainError) -> Value
    ) async throws(DomainError) -> Value {
        await Task.yield()
        if let writeGate { for await _ in writeGate {} }
        return try state.withLock { state throws(DomainError) in
            if let writeFailure = state.writeFailure { throw writeFailure }
            let value = try change(&state.categories)
            state.sendToSubscribers()
            return value
        }
    }
}
