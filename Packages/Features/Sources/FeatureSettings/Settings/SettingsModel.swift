import CoreDomain
import Foundation
import Observation

@Observable
public final class SettingsModel {
    private(set) var limit = RowReading<Amount?>.waiting
    private(set) var accounts = RowReading<[Account]>.waiting
    private(set) var categories = RowReading<Int>.waiting
    private(set) var readAttempt = 1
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

    func observe() async {
        async let accountsEnd: Void = followAccounts()
        async let categoriesEnd: Void = followCategories()
        async let limitEnd: Void = followLimit()
        _ = await (accountsEnd, categoriesEnd, limitEnd)
    }

    func comeBack() {
        dayChanged()
        guard hasFailedRead else { return }
        hasFailedRead = false
        readAttempt += 1
    }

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
            if self[keyPath: row] == .waiting { self[keyPath: row] = .failed }
        }
    }
}
