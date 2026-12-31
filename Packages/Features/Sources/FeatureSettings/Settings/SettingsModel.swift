import CoreDomain
import Foundation
import Observation

/// Reads what the rows of Ajustes say under their names. `docs/product/settings.md`.
@Observable
public final class SettingsModel {
    /// The one of the current Month, if it has one.
    private(set) var limit = RowReading<Amount?>.waiting
    /// In the order they were created.
    private(set) var accounts = RowReading<[Account]>.waiting
    /// How many there are, of both types.
    private(set) var categories = RowReading<Int>.waiting
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// Of any row. Only another try takes it away: a row that is read well says nothing of the others.
    private(set) var hasFailedRead = false

    private var month: Month

    private let accountRepository: any AccountRepository
    private let categoryRepository: any CategoryRepository
    private let limitRepository: any MonthlyLimitRepository
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(
        accounts: any AccountRepository,
        categories: any CategoryRepository,
        limits: any MonthlyLimitRepository,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        accountRepository = accounts
        categoryRepository = categories
        limitRepository = limits
        self.clock = clock
        self.timeZone = timeZone
        month = Day(clock.now, in: timeZone).month
    }

    /// Reads, and follows every change, until the screen leaves.
    func observe() async {
        async let accountsEnd: Void = followAccounts()
        async let categoriesEnd: Void = followCategories()
        async let limitEnd: Void = followLimit()
        _ = await (accountsEnd, categoriesEnd, limitEnd)
    }

    /// The day can change while nobody looks, and whatever failed gets another try.
    func comeBack() {
        dayChanged()
        guard hasFailedRead else { return }
        hasFailedRead = false
        readAttempt += 1
    }

    /// A new Month has its own limit. The one of the old Month never stays in the row.
    func dayChanged() {
        let current = Day(clock.now, in: timeZone).month
        guard current != month else { return }
        month = current
        limit = .waiting
        readAttempt += 1
    }

    private func followLimit() async {
        await follow(limitRepository.limit(for: month), into: \.limit) { $0 }
    }

    private func followAccounts() async {
        await follow(accountRepository.accounts, into: \.accounts) { $0 }
    }

    private func followCategories() async {
        await follow(categoryRepository.categories, into: \.categories) { $0.count }
    }

    private func follow<Read: Sendable, Value>(
        _ reads: any AsyncSequence<Read, DomainError>,
        into row: ReferenceWritableKeyPath<SettingsModel, RowReading<Value>>,
        value: (Read) -> Value
    ) async {
        let monthAtStart = month
        do {
            for try await read in reads {
                // Every row is read again in a new Month, and it can start before the screen stops this read.
                guard monthAtStart == month else { return }
                self[keyPath: row] = .read(value(read))
            }
        } catch {
            guard !Task.isCancelled, monthAtStart == month else { return }
            hasFailedRead = true
            // What was read before stays, and nothing is said.
            if self[keyPath: row] == .waiting { self[keyPath: row] = .failed }
        }
    }
}
