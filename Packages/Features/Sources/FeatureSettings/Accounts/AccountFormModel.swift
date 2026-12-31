import CoreDomain
import Observation

@Observable
public final class AccountFormModel {
    enum Answer: Equatable {
        case blankName
        case nameTaken
        case nameTooLong
        case addFailed
        case saveFailed
        case deleteFailed
        case accountGone

        var isAboutName: Bool {
            switch self {
            case .blankName, .nameTaken, .nameTooLong: true
            case .addFailed, .saveFailed, .deleteFailed, .accountGone: false
            }
        }
    }

    let account: Account?
    private(set) var added: Account?
    private(set) var name: String
    private(set) var type: AccountType

    private var lastTry = LastTry<Answer>.none
    private var accounts: [CountedAccount]
    private var refusedDeletion: DomainError?
    private let repository: any AccountRepository

    init(account: Account?, among accounts: [CountedAccount], repository: any AccountRepository) {
        self.account = account
        self.accounts = accounts
        self.repository = repository
        name = account?.name ?? ""
        type = account?.type ?? .bank
    }

    public convenience init(accounts repository: any AccountRepository) {
        self.init(account: nil, among: [], repository: repository)
    }

    var answer: Answer? {
        lastTry.answer
    }

    var acceptsTaps: Bool {
        lastTry.acceptsTaps
    }

    var canSave: Bool {
        guard let account else { return true }
        return account.isChanged(name: name, type: type)
    }

    var deletionRefusal: DomainError? {
        guard let stored = accounts.first(where: { $0.account.id == account?.id }) else { return nil }
        return accounts.map(\.account).deletionRefusal(movements: stored.movements) ?? refusedDeletion
    }

    func observe() async {
        do {
            for try await live in repository.countedAccounts {
                accounts = live
                refusedDeletion = nil
            }
        } catch {
            // What was known stays: the write looks again.
            return
        }
    }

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
