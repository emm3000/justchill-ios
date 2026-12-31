import CoreDomain
import Foundation
import Synchronization

public final class InMemoryAccountRepository: AccountRepository {
    private struct State {
        var accounts: [Account]
        var writeFailure: DomainError?
        var subscribers: [UUID: AsyncStream<[Account]>.Continuation] = [:]
        var countedSubscribers: [UUID: AsyncStream<[CountedAccount]>.Continuation] = [:]
    }

    private let state: Mutex<State>
    private let movementCounts: [AccountID: Int]
    private let writeGate: AsyncStream<Void>?

    /// `movementCounts` holds the live Movements of each Account that has any.
    /// With a `writeFailure`, each write fails until `stopFailing()`.
    /// With a `writeGate`, each write waits until that stream is finished.
    public init(
        accounts: [Account],
        movementCounts: [AccountID: Int] = [:],
        writeFailure: DomainError? = nil,
        writeGate: AsyncStream<Void>? = nil
    ) {
        state = Mutex(State(accounts: accounts, writeFailure: writeFailure))
        self.movementCounts = movementCounts
        self.writeGate = writeGate
    }

    public var stored: [Account] {
        state.withLock { $0.accounts }
    }

    public func stopFailing() {
        state.withLock { $0.writeFailure = nil }
    }

    public var accounts: any AsyncSequence<[Account], DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: [Account].self)
        let subscriberID = UUID()
        state.withLock { state in
            state.subscribers[subscriberID] = continuation
            continuation.yield(state.accounts)
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
    }

    public var countedAccounts: any AsyncSequence<[CountedAccount], DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: [CountedAccount].self)
        let subscriberID = UUID()
        state.withLock { state in
            state.countedSubscribers[subscriberID] = continuation
            continuation.yield(counted(state.accounts))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.countedSubscribers[subscriberID] = nil }
        }
        return NeverFailingSequence(stream)
    }

    public func add(name: String, type: AccountType) async throws(DomainError) -> Account {
        try await write { accounts throws(DomainError) in
            let account = Account(
                id: AccountID(UUID().uuidString), name: try accounts.name(name, for: nil), type: type)
            accounts.append(account)
            return account
        }
    }

    public func edit(_ id: AccountID, name: String, type: AccountType) async throws(DomainError) {
        try await write { accounts throws(DomainError) in
            guard let index = accounts.firstIndex(where: { $0.id == id }) else { throw DomainError.accountGone }
            accounts[index] = Account(id: id, name: try accounts.name(name, for: id), type: type)
        }
    }

    public func delete(_ id: AccountID) async throws(DomainError) {
        try await write { [movementCounts] accounts throws(DomainError) in
            guard accounts.contains(where: { $0.id == id }) else { return }
            if let refusal = accounts.deletionRefusal(movements: movementCounts[id, default: 0]) { throw refusal }
            accounts.removeAll { $0.id == id }
        }
    }

    private func write<Value: Sendable>(
        _ change: @Sendable (inout [Account]) throws(DomainError) -> Value
    ) async throws(DomainError) -> Value {
        await Task.yield()
        if let writeGate { for await _ in writeGate {} }
        return try state.withLock { state throws(DomainError) in
            if let writeFailure = state.writeFailure { throw writeFailure }
            let value = try change(&state.accounts)
            for subscriber in state.subscribers.values {
                subscriber.yield(state.accounts)
            }
            for subscriber in state.countedSubscribers.values {
                subscriber.yield(counted(state.accounts))
            }
            return value
        }
    }

    private func counted(_ accounts: [Account]) -> [CountedAccount] {
        accounts.map { CountedAccount(account: $0, movements: movementCounts[$0.id, default: 0]) }
    }
}
