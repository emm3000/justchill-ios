import CoreDomain
import Observation

/// Collects the name and the type of an Account, and adds, changes or deletes it. `docs/product/accounts.md`,
/// "The form".
@Observable
public final class AccountFormModel {
    /// Why the last thing the person did was refused.
    enum Answer: Equatable {
        case blankName
        case nameTaken
        case nameTooLong
        case addFailed
        case saveFailed
        case deleteFailed
        case accountGone

        /// It goes under the name. The others go over the main action.
        var isAboutName: Bool {
            switch self {
            case .blankName, .nameTaken, .nameTooLong: true
            case .addFailed, .saveFailed, .deleteFailed, .accountGone: false
            }
        }
    }

    /// The one that is changed, as it was when the form opened. Nil for a new one.
    let account: Account?
    /// The new one as it was stored. Nil until then.
    private(set) var added: Account?
    /// As typed, with the spaces at its ends.
    private(set) var name: String
    private(set) var type: AccountType

    private var lastTry = LastTry<Answer>.none
    /// The live ones.
    private var accounts: [CountedAccount]
    /// What the last delete answered, until the Accounts are read again.
    private var refusedDeletion: DomainError?
    private let repository: any AccountRepository

    /// `accounts` are the live ones that were read last.
    init(account: Account?, among accounts: [CountedAccount], repository: any AccountRepository) {
        self.account = account
        self.accounts = accounts
        self.repository = repository
        name = account?.name ?? ""
        type = account?.type ?? .bank
    }

    /// For a new one.
    public convenience init(accounts repository: any AccountRepository) {
        self.init(account: nil, among: [], repository: repository)
    }

    var answer: Answer? {
        lastTry.answer
    }

    /// False while it saves or deletes, and after it until the form is gone.
    var acceptsTaps: Bool {
        lastTry.acceptsTaps
    }

    var canSave: Bool {
        guard let account else { return true }
        return account.isChanged(name: name, type: type)
    }

    /// Why the Account cannot be deleted. Nil when it can.
    var deletionRefusal: DomainError? {
        guard let stored = accounts.first(where: { $0.account.id == account?.id }) else { return nil }
        return accounts.map(\.account).deletionRefusal(movements: stored.movements) ?? refusedDeletion
    }

    /// Follows the ledger until the form leaves. When it cannot be read, what was known stays: the write looks again.
    func observe() async {
        do {
            for try await live in repository.countedAccounts {
                accounts = live
                refusedDeletion = nil
            }
        } catch {
            return
        }
    }

    /// Text that does not fit is refused whole.
    func changeName(to typed: String) {
        // A refused field is put back to the old text, and the refusal has to outlive that.
        guard acceptsTaps, typed != name else { return }
        guard Account.nameFits(typed, replacing: name) else {
            lastTry = .refused(.nameTooLong)
            return
        }
        name = typed
        lastTry = .none
    }

    func pick(_ type: AccountType) {
        guard acceptsTaps else { return }
        self.type = type
    }

    /// True when it was saved, and the form has to close.
    func save() async -> Bool {
        guard acceptsTaps, canSave else { return false }
        return await write(failingAs: account == nil ? .addFailed : .saveFailed) { [self] () throws(DomainError) in
            if let account {
                try await repository.edit(account.id, name: name, type: type)
            } else {
                added = try await repository.add(name: name, type: type)
            }
        }
    }

    /// True when it was deleted, and the form has to close.
    func delete() async -> Bool {
        guard acceptsTaps, let account, deletionRefusal == nil else { return false }
        return await write(failingAs: .deleteFailed) { [self] () throws(DomainError) in
            try await repository.delete(account.id)
        }
    }

    private func write(
        failingAs failure: Answer, _ change: () async throws(DomainError) -> Void
    ) async -> Bool {
        lastTry = .writing
        do {
            try await change()
            lastTry = .done
            return true
        } catch {
            settle(error, as: failure)
            return false
        }
    }

    private func settle(_ error: DomainError, as failure: Answer) {
        switch error {
        case .blankName: lastTry = .refused(.blankName)
        case .accountNameTaken: lastTry = .refused(.nameTaken)
        case .accountGone: lastTry = .refused(.accountGone)
        case .onlyAccount, .accountInUse:
            lastTry = .none
            refusedDeletion = error
        default: lastTry = Task.isCancelled ? .none : .refused(failure)
        }
    }
}
