import CoreDomain
import Foundation
import Synchronization

public final class InMemoryCategoryRepository: CategoryRepository {
    private struct State {
        var categories: [CoreDomain.Category]
        var writeFailure: DomainError?
        var subscribers: [UUID: AsyncStream<[CoreDomain.Category]>.Continuation] = [:]
        var listSubscribers: [UUID: AsyncStream<CategoryList>.Continuation] = [:]
    }

    private let state: Mutex<State>
    private let movementCounts: [CategoryID: Int]
    private let uncategorizedSpends: Int
    private let clock: any WallClock
    private let writeGate: AsyncStream<Void>?

    /// `movementCounts` holds the live Movements of each Category that has any. `clock` dates what is added.
    /// With a `writeFailure`, each write fails until `stopFailing()`.
    /// With a `writeGate`, each write waits until that stream is finished.
    public init(
        categories: [CoreDomain.Category],
        movementCounts: [CategoryID: Int] = [:],
        uncategorizedSpends: Int = 0,
        clock: any WallClock = FixedClock(now: .distantPast),
        writeFailure: DomainError? = nil,
        writeGate: AsyncStream<Void>? = nil
    ) {
        state = Mutex(State(categories: categories, writeFailure: writeFailure))
        self.movementCounts = movementCounts
        self.uncategorizedSpends = uncategorizedSpends
        self.clock = clock
        self.writeGate = writeGate
    }

    public var stored: [CoreDomain.Category] {
        state.withLock { $0.categories }
    }

    public func stopFailing() {
        state.withLock { $0.writeFailure = nil }
    }

    public var categories: any AsyncSequence<[CoreDomain.Category], DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: [CoreDomain.Category].self)
        let subscriberID = UUID()
        state.withLock { state in
            state.subscribers[subscriberID] = continuation
            continuation.yield(state.categories)
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
    }

    public var list: any AsyncSequence<CategoryList, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: CategoryList.self)
        let subscriberID = UUID()
        state.withLock { state in
            state.listSubscribers[subscriberID] = continuation
            continuation.yield(list(of: state.categories))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.listSubscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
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
            for subscriber in state.subscribers.values {
                subscriber.yield(state.categories)
            }
            for subscriber in state.listSubscribers.values {
                subscriber.yield(list(of: state.categories))
            }
            return value
        }
    }

    private func list(of categories: [CoreDomain.Category]) -> CategoryList {
        let counted = categories.map { CountedCategory(category: $0, movements: movementCounts[$0.id, default: 0]) }
        return CategoryList(categories: counted.inListOrder(), uncategorizedSpends: uncategorizedSpends)
    }
}
