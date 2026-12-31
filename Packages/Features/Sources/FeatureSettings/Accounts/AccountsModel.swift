import CoreDomain
import CoreUI
import Observation

@Observable
public final class AccountsModel {
    enum Phase: Equatable {
        case loading
        case loaded(AccountsContents, isOutdated: Bool)
        case failed
    }

    private enum Reading {
        case waiting
        case read([CountedAccount], isOutdated: Bool)
        case failed
    }

    private(set) var readAttempt = 1

    private var reading = Reading.waiting
    private var taps = SuggestionTaps()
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

    var hasAddFailed: Bool {
        taps.hasFailed
    }

    var accountToPick: Account? {
        guard !isFormOpen, !taps.isAdding, !hasAddFailed else { return nil }
        return lastAdded
    }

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

    func readAgain() {
        readAttempt += 1
        if case .failed = reading { reading = .waiting }
    }

    func comeBack() {
        switch reading {
        case .waiting, .read(_, isOutdated: false): return
        case .read(_, isOutdated: true), .failed: readAgain()
        }
    }

    @discardableResult
    func add(_ suggestion: SuggestedAccount) async -> SuggestionOutcome? {
        guard case .loaded(let contents, _) = phase,
            contents.suggestions.contains(AccountSuggestion(account: suggestion, isTapped: false)),
            taps.start(suggestion)
        else { return nil }
        let outcome = await repository.add(suggestion)
        taps.finish(suggestion, as: outcome)
        if case .added(let account) = outcome { lastAdded = account }
        // Of taps that ran together, one that failed leaves nothing to pick.
        if !taps.isAdding, taps.hasFailed { lastAdded = nil }
        return outcome
    }

    func makeFormModel(for account: Account?) -> AccountFormModel {
        AccountFormModel(account: account, among: readAccounts, repository: repository)
    }

    func formOpened() {
        taps.forgetFailure()
        isFormOpen = true
    }

    func formFinished(adding added: Account?) {
        taps.forgetAdded()
        if let added { lastAdded = added }
    }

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
