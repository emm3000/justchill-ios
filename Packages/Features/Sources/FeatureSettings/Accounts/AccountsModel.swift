import CoreDomain
import Observation

/// Lists the Accounts and adds the suggested ones with a tap. `docs/product/accounts.md`.
@Observable
public final class AccountsModel {
    enum Phase: Equatable {
        case loading
        /// Outdated when a later read failed. What was read before stays.
        case loaded(AccountsContents, isOutdated: Bool)
        case failed
    }

    private enum Reading {
        case waiting
        case read([CountedAccount], isOutdated: Bool)
        case failed
    }

    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    /// The last tap on a suggestion added nothing.
    private(set) var hasAddFailed = false

    private var reading = Reading.waiting
    private var tapped: Set<SuggestedAccount> = []
    private let repository: any AccountRepository

    public init(accounts: any AccountRepository) {
        repository = accounts
    }

    var phase: Phase {
        switch reading {
        case .waiting: .loading
        case .read(let accounts, let isOutdated):
            .loaded(AccountsContents(accounts, tapped: tapped), isOutdated: isOutdated)
        case .failed: .failed
        }
    }

    /// Reads the Accounts, and every change in them, until the screen leaves.
    func observe() async {
        do {
            for try await accounts in repository.countedAccounts {
                reading = .read(accounts, isOutdated: false)
            }
        } catch {
            guard !Task.isCancelled else { return }
            showFailure()
        }
    }

    /// "Reintentar". The rows on screen stay until the answer comes.
    func readAgain() {
        readAttempt += 1
        if case .failed = reading { reading = .waiting }
    }

    /// A read that failed gets another try.
    func comeBack() {
        switch reading {
        case .waiting, .read(_, isOutdated: false): return
        case .read(_, isOutdated: true), .failed: readAgain()
        }
    }

    /// True when it could not be added, which has to be said.
    @discardableResult
    func add(_ suggestion: SuggestedAccount) async -> Bool {
        guard case .loaded(let contents, _) = phase,
            contents.suggestions.contains(AccountsContents.Suggestion(account: suggestion, isTapped: false))
        else { return false }
        hasAddFailed = false
        tapped.insert(suggestion)
        do {
            _ = try await repository.add(name: suggestion.name, type: suggestion.type)
            return false
        } catch {
            tapped.remove(suggestion)
            // With the name taken meanwhile it is already there, and there is nothing to say.
            guard error != .accountNameTaken, !Task.isCancelled else { return false }
            // Only a new tap takes it away: another add can end after this one.
            hasAddFailed = true
            return true
        }
    }

    /// The form for `account`, or for a new one.
    func makeFormModel(for account: Account?) -> AccountFormModel {
        AccountFormModel(account: account, among: readAccounts, repository: repository)
    }

    func formOpened() {
        hasAddFailed = false
    }

    /// The form saved or deleted an Account. Those added with a tap join the list.
    func formFinished() {
        tapped = []
    }

    private var readAccounts: [CountedAccount] {
        if case .read(let accounts, _) = reading { accounts } else { [] }
    }

    private func showFailure() {
        // With no Account on screen, nobody knows which suggestions are missing.
        reading = readAccounts.isEmpty ? .failed : .read(readAccounts, isOutdated: true)
    }
}
