import CoreDomain
import Foundation
import Synchronization

public final class InMemoryAccountRepository: AccountRepository {
    private struct State {
        var accounts: [Account]
        var movementCounts: [AccountID: Int]
        var writeFailure: DomainError?
        var readFailure: DomainError?
        var subscribers: [UUID: AsyncStream<Result<[Account], DomainError>>.Continuation] = [:]
        var countedSubscribers: [UUID: AsyncStream<Result<[CountedAccount], DomainError>>.Continuation] = [:]

        var countedAccounts: [CountedAccount] {
            accounts.map { CountedAccount(account: $0, movements: movementCounts[$0.id, default: 0]) }
        }

        func sendToSubscribers() {
            for subscriber in subscribers.values {
                subscriber.yield(.success(accounts))
            }
            for subscriber in countedSubscribers.values {
                subscriber.yield(.success(countedAccounts))
            }
        }
    }

    private let state: Mutex<State>
    private let writeGate: AsyncStream<Void>?
    private let withholdsReads: Bool

    /// `movementCounts` holds the live Movements of each Account that has any.
    /// With a `writeFailure` or a `readFailure`, each write or read fails until `stopFailing()`.
    /// With a `writeGate`, each write waits until that stream is finished.
    /// With `withholdsReads`, no read ever answers.
    public init(
        accounts: [Account],
        movementCounts: [AccountID: Int] = [:],
        writeFailure: DomainError? = nil,
        readFailure: DomainError? = nil,
        writeGate: AsyncStream<Void>? = nil,
        withholdsReads: Bool = false
    ) {
        state = Mutex(
            State(
                accounts: accounts, movementCounts: movementCounts, writeFailure: writeFailure,
                readFailure: readFailure))
        self.writeGate = writeGate
        self.withholdsReads = withholdsReads
    }

    public var stored: [Account] {
        state.withLock { $0.accounts }
    }

    public func stopFailing() {
        state.withLock {
            $0.writeFailure = nil
            $0.readFailure = nil
        }
    }

    /// Every read already running fails with `failure`. One asked for later works again.
    public func failReads(with failure: DomainError) {
        let (running, countedRunning) = state.withLock {
            (Array($0.subscribers.values), Array($0.countedSubscribers.values))
        }
        for subscriber in running {
            subscriber.yield(.failure(failure))
            subscriber.finish()
        }
        for subscriber in countedRunning {
            subscriber.yield(.failure(failure))
            subscriber.finish()
        }
    }

    /// As when Movements are noted or deleted elsewhere.
    public func changeMovementCount(of id: AccountID, to count: Int) {
        state.withLock { state in
            state.movementCounts[id] = count
            state.sendToSubscribers()
        }
    }

    public var accounts: any AsyncSequence<[Account], DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<[Account], DomainError>.self)
        guard !withholdsReads else { return ResultSequence(stream) }
        let subscriberID = UUID()
        state.withLock { state in
            if let readFailure = state.readFailure {
                continuation.yield(.failure(readFailure))
                return
            }
            state.subscribers[subscriberID] = continuation
            continuation.yield(.success(state.accounts))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    public var countedAccounts: any AsyncSequence<[CountedAccount], DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<[CountedAccount], DomainError>.self)
        guard !withholdsReads else { return ResultSequence(stream) }
        let subscriberID = UUID()
        state.withLock { state in
            if let readFailure = state.readFailure {
                continuation.yield(.failure(readFailure))
                return
            }
            state.countedSubscribers[subscriberID] = continuation
            continuation.yield(.success(state.countedAccounts))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.countedSubscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    public func add(name: String, type: AccountType) async throws(DomainError) -> Account {
        try await write { state throws(DomainError) in
            let account = Account(
                id: AccountID(UUID().uuidString), name: try state.accounts.name(name, for: nil), type: type)
            state.accounts.append(account)
            return account
        }
    }

    public func edit(_ id: AccountID, name: String, type: AccountType) async throws(DomainError) {
        try await write { state throws(DomainError) in
            guard let index = state.accounts.firstIndex(where: { $0.id == id }) else { throw DomainError.accountGone }
            state.accounts[index] = Account(id: id, name: try state.accounts.name(name, for: id), type: type)
        }
    }

    public func delete(_ id: AccountID) async throws(DomainError) {
        try await write { state throws(DomainError) in
            guard state.accounts.contains(where: { $0.id == id }) else { return }
            if let refusal = state.accounts.deletionRefusal(movements: state.movementCounts[id, default: 0]) {
                throw refusal
            }
            state.accounts.removeAll { $0.id == id }
        }
    }

    private func write<Value: Sendable>(
        _ change: @Sendable (inout State) throws(DomainError) -> Value
    ) async throws(DomainError) -> Value {
        await Task.yield()
        if let writeGate { for await _ in writeGate {} }
        return try state.withLock { state throws(DomainError) in
            if let writeFailure = state.writeFailure { throw writeFailure }
            let value = try change(&state)
            state.sendToSubscribers()
            return value
        }
    }
}
