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
        var categories: [CoreDomain.Category]
        var withholdsReads: Bool
        var readFailure: DomainError?
        var subscribers: [UUID: Subscriber] = [:]
    }

    private let state: Mutex<State>
    private let accounts: [Account]
    private let deletedAccountIDs: Set<AccountID>
    private let limitChanges: [MonthlyLimitChange]

    /// `accounts` holds the one of each Movement, deleted ones too, and `categories` only the live ones.
    /// With a `readFailure`, each read fails until `stopFailing()`.
    /// With `withholdsReads`, nothing arrives until `answerReads()`.
    public init(
        movements: [Movement] = [],
        categories: [CoreDomain.Category] = [],
        accounts: [Account] = [],
        deletedAccountIDs: Set<AccountID> = [],
        limitChanges: [MonthlyLimitChange] = [],
        readFailure: DomainError? = nil,
        withholdsReads: Bool = false
    ) {
        state = Mutex(
            State(
                movements: movements, categories: categories, withholdsReads: withholdsReads, readFailure: readFailure))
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
            if !state.withholdsReads {
                continuation.yield(.success(ledger(for: month, in: state)))
            }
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
            answerReads(of: state)
        }
    }

    /// The live Categories from now on, which the reads already running get.
    public func store(categories: [CoreDomain.Category]) {
        state.withLock { state in
            state.categories = categories
            answerReads(of: state)
        }
    }

    /// Ends `withholdsReads`: the reads already running get their ledger.
    public func answerReads() {
        state.withLock { state in
            state.withholdsReads = false
            answerReads(of: state)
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

    /// Each read asked for until `stopFailing()` fails. The ones already running go on.
    public func failNextReads(with failure: DomainError) {
        state.withLock { $0.readFailure = failure }
    }

    public func stopFailing() {
        state.withLock { $0.readFailure = nil }
    }

    private func answerReads(of state: State) {
        for subscriber in state.subscribers.values {
            subscriber.continuation.yield(.success(ledger(for: subscriber.month, in: state)))
        }
    }

    private func ledger(for month: Month, in state: State) -> MonthReportLedger {
        MonthReportLedger(
            month: month,
            movements: state.movements,
            categories: state.categories,
            accounts: accounts,
            deletedAccountIDs: deletedAccountIDs,
            limitChanges: limitChanges
        )
    }
}
