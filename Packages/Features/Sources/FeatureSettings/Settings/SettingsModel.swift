import CoreDomain
import Observation

/// Reads what the rows of Ajustes say under their names. `docs/product/settings.md`.
@Observable
public final class SettingsModel {
    /// What the row "Con qué pagas" knows.
    enum AccountsReading: Equatable {
        case waiting
        /// In the order they were created.
        case read([Account])
        case failed
    }

    private(set) var accounts = AccountsReading.waiting
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    private var hasFailedRead = false

    private let accountRepository: any AccountRepository

    public init(accounts: any AccountRepository) {
        accountRepository = accounts
    }

    /// Reads, and follows every change, until the screen leaves.
    func observe() async {
        do {
            for try await live in accountRepository.accounts {
                accounts = .read(live)
                hasFailedRead = false
            }
        } catch {
            guard !Task.isCancelled else { return }
            hasFailedRead = true
            // What was read before stays, and nothing is said.
            if accounts == .waiting { accounts = .failed }
        }
    }

    /// Whatever failed gets another try.
    func comeBack() {
        guard hasFailedRead else { return }
        hasFailedRead = false
        readAttempt += 1
    }
}
