import CoreDomain
import Synchronization

/// Accounts for a test that needs a read to fail after another, or to work after one that failed.
/// Only `accounts` is scripted: the counted read and every write fail.
public final class ScriptedAccountRepository: AccountRepository {
    private let reads: Mutex<[[Result<[Account], DomainError>]]>

    /// One list of results for each time `accounts` is asked for, in order.
    public init(reads: [[Result<[Account], DomainError>]]) {
        self.reads = Mutex(reads)
    }

    public var accounts: any AsyncSequence<[Account], DomainError> {
        ScriptedSequence(results: reads.withLock { $0.isEmpty ? [] : $0.removeFirst() })
    }

    public var countedAccounts: any AsyncSequence<[CountedAccount], DomainError> {
        FailingSequence<[CountedAccount]>(failure: .storageFailure)
    }

    public func add(name: String, type: AccountType) async throws(DomainError) -> Account {
        throw DomainError.storageFailure
    }

    public func edit(_ id: AccountID, name: String, type: AccountType) async throws(DomainError) {
        throw DomainError.storageFailure
    }

    public func delete(_ id: AccountID) async throws(DomainError) {
        throw DomainError.storageFailure
    }
}

private struct ScriptedSequence: AsyncSequence {
    typealias Element = [Account]
    typealias Failure = DomainError

    struct AsyncIterator: AsyncIteratorProtocol {
        var results: ArraySlice<Result<[Account], DomainError>>

        mutating func next(isolation actor: isolated (any Actor)?) async throws(DomainError) -> [Account]? {
            try results.popFirst()?.get()
        }
    }

    let results: [Result<[Account], DomainError>]

    func makeAsyncIterator() -> AsyncIterator {
        AsyncIterator(results: results[...])
    }
}
