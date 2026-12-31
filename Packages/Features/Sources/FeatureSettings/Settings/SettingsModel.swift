import CoreDomain
import Observation

/// Reads what the rows of Ajustes say under their names. `docs/product/settings.md`.
@Observable
public final class SettingsModel {
    /// In the order they were created.
    private(set) var accounts = RowReading<[Account]>.waiting
    /// How many there are, of both types.
    private(set) var categories = RowReading<Int>.waiting
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// Of any row. Only another try takes it away: a row that is read well says nothing of the others.
    private(set) var hasFailedRead = false

    private let accountRepository: any AccountRepository
    private let categoryRepository: any CategoryRepository

    public init(accounts: any AccountRepository, categories: any CategoryRepository) {
        accountRepository = accounts
        categoryRepository = categories
    }

    /// Reads, and follows every change, until the screen leaves.
    func observe() async {
        async let accountsEnd: Void = followAccounts()
        async let categoriesEnd: Void = followCategories()
        _ = await (accountsEnd, categoriesEnd)
    }

    /// Whatever failed gets another try.
    func comeBack() {
        guard hasFailedRead else { return }
        hasFailedRead = false
        readAttempt += 1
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
        do {
            for try await read in reads {
                self[keyPath: row] = .read(value(read))
            }
        } catch {
            guard !Task.isCancelled else { return }
            hasFailedRead = true
            // What was read before stays, and nothing is said.
            if self[keyPath: row] == .waiting { self[keyPath: row] = .failed }
        }
    }
}
