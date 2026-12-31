import CoreDomain
import CoreUI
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

    private var reading = Reading.waiting
    private var taps = SuggestionTaps()
    /// By a tap or by the form.
    private var lastAdded: Account?
    private var isFormOpen = false
    private let repository: any AccountRepository

    public init(accounts: any AccountRepository) {
        repository = accounts
    }

    var phase: Phase {
        switch reading {
        case .waiting: .loading
        case .read(let accounts, let isOutdated):
            .loaded(AccountsContents(accounts, tapped: taps.tapped), isOutdated: isOutdated)
        case .failed: .failed
        }
    }

    /// Something tapped was not added.
    var hasAddFailed: Bool {
        taps.hasFailed
    }

    /// What a page that was opened to pick an Account closes with. It waits for every tap to end and for the form to
    /// close. Nil after a failure, which the page stays to say.
    var accountToPick: Account? {
        guard !isFormOpen, !taps.isAdding, !hasAddFailed else { return nil }
        return lastAdded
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
            contents.suggestions.contains(AccountSuggestion(account: suggestion, isTapped: false)),
            taps.start(suggestion)
        else { return false }
        let outcome = await repository.add(suggestion)
        taps.finish(suggestion, as: outcome)
        if case .added(let account) = outcome { lastAdded = account }
        // Of taps that ran together, one that failed leaves nothing to pick.
        if !taps.isAdding, taps.hasFailed { lastAdded = nil }
        return outcome == .failed
    }

    /// The form for `account`, or for a new one.
    func makeFormModel(for account: Account?) -> AccountFormModel {
        AccountFormModel(account: account, among: readAccounts, repository: repository)
    }

    func formOpened() {
        taps.forgetFailure()
        isFormOpen = true
    }

    /// The form saved or deleted an Account, or added `added`. Those added with a tap join the list.
    func formFinished(adding added: Account?) {
        taps.forgetAdded()
        if let added { lastAdded = added }
    }

    /// The form is gone, by any way out.
    func formClosed() {
        isFormOpen = false
    }

    private var readAccounts: [CountedAccount] {
        if case .read(let accounts, _) = reading { accounts } else { [] }
    }

    private func showFailure() {
        // With no Account on screen, nobody knows which suggestions are missing.
        reading = readAccounts.isEmpty ? .failed : .read(readAccounts, isOutdated: true)
    }
}
