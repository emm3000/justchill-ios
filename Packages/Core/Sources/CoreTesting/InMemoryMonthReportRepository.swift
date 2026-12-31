import CoreDomain
import Foundation
import Synchronization

public final class InMemoryMonthReportRepository: MonthReportRepository {
    private struct Subscriber {
        let month: Month
        let continuation: AsyncStream<Result<MonthReportLedger, DomainError>>.Continuation
    }

    private struct State {
        var movements: [Movement]
        var readFailure: DomainError?
        var subscribers: [UUID: Subscriber] = [:]
    }

    private let state: Mutex<State>
    private let categories: [CoreDomain.Category]
    private let accounts: [Account]
    private let deletedAccountIDs: Set<AccountID>
    private let limitChanges: [MonthlyLimitChange]

    /// `accounts` holds the one of each Movement, deleted ones too, and `categories` only the live ones.
    /// With a `readFailure`, each read fails until `stopFailing()`.
    public init(
        movements: [Movement] = [],
        categories: [CoreDomain.Category] = [],
        accounts: [Account] = [],
        deletedAccountIDs: Set<AccountID> = [],
        limitChanges: [MonthlyLimitChange] = [],
        readFailure: DomainError? = nil
    ) {
        state = Mutex(State(movements: movements, readFailure: readFailure))
        self.categories = categories
        self.accounts = accounts
        self.deletedAccountIDs = deletedAccountIDs
        self.limitChanges = limitChanges
    }

    public func ledger(for month: Month) -> any AsyncSequence<MonthReportLedger, DomainError> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<MonthReportLedger, DomainError>.self)
        let subscriberID = UUID()
        state.withLock { state in
            if let readFailure = state.readFailure {
                continuation.yield(.failure(readFailure))
                return
            }
            state.subscribers[subscriberID] = Subscriber(month: month, continuation: continuation)
            continuation.yield(.success(ledger(for: month, of: state.movements)))
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers[subscriberID] = nil }
        }
        return ResultSequence(stream)
    }

    /// What is stored from now on, which the reads already running get.
    public func store(_ movements: [Movement]) {
        state.withLock { state in
            state.movements = movements
            for subscriber in state.subscribers.values {
                subscriber.continuation.yield(.success(ledger(for: subscriber.month, of: movements)))
            }
        }
    }

    /// The reads already running fail, and each one asked for until `stopFailing()`.
    public func failReads(with failure: DomainError) {
        let running = state.withLock { state in
            state.readFailure = failure
            return Array(state.subscribers.values)
        }
        for subscriber in running {
            subscriber.continuation.yield(.failure(failure))
            subscriber.continuation.finish()
        }
    }

    public func stopFailing() {
        state.withLock { $0.readFailure = nil }
    }

    private func ledger(for month: Month, of movements: [Movement]) -> MonthReportLedger {
        MonthReportLedger(
            month: month,
            movements: movements,
            categories: categories,
            accounts: accounts,
            deletedAccountIDs: deletedAccountIDs,
            limitChanges: limitChanges
        )
    }
}
