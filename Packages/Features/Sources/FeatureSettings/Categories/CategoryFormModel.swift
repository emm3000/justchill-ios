import CoreDomain
import Observation

@Observable
public final class CategoryFormModel {
    enum Phase: Equatable {
        case loading
        case loaded(EditedCategory)
        case gone
        case failed
    }

    enum Answer: Equatable {
        case nameTaken
        case nameReserved
        case saveFailed
        case deleteFailed
    }

    private enum Subject {
        case new(CategoryType, name: String, amount: Amount?)
        case stored(CategoryID)
    }

    private enum Reading {
        case waiting
        case read(CountedCategory, isOutdated: Bool)
        case gone(CountedCategory?)
        case failed
    }

    private(set) var readAttempt = 1

    private var reading = Reading.waiting
    private var touched = TouchedValues()
    private var lastTry = LastTry<Answer>.none
    private let subject: Subject
    private let repository: any CategoryRepository

    public init(
        newOf type: CategoryType, named name: String? = nil, saving amount: Amount? = nil,
        categories: any CategoryRepository
    ) {
        subject = .new(type, name: name ?? "", amount: amount)
        repository = categories
    }

    public init(for categoryID: CategoryID, categories: any CategoryRepository) {
        subject = .stored(categoryID)
        repository = categories
    }

    var phase: Phase {
        switch subject {
        case .new(let type, let name, let amount):
            .loaded(EditedCategory(newOf: type, named: name, saving: amount, touched: touched))
        case .stored:
            switch reading {
            case .waiting: .loading
            case .read(let counted, _): .loaded(EditedCategory(counted.category, touched: touched))
            // Its own delete is read here too, while the page leaves. That is no news to the person.
            case .gone(let last?) where !acceptsTaps: .loaded(EditedCategory(last.category, touched: touched))
            case .gone: .gone
            case .failed: .failed
            }
        }
    }

    var edited: EditedCategory? {
        if case .loaded(let edited) = phase { edited } else { nil }
    }

    var hasChanges: Bool {
        edited?.hasChanges ?? false
    }

    var movements: Int? {
        switch reading {
        case .read(let counted, isOutdated: false): counted.movements
        case .gone(let last): last?.movements
        case .waiting, .read(_, isOutdated: true), .failed: nil
        }
    }

    var answer: Answer? {
        lastTry.answer
    }

    var acceptsTaps: Bool {
        lastTry.acceptsTaps
    }

    func observe() async {
        guard case .stored(let categoryID) = subject else { return }
        do {
            for try await list in repository.list {
                receive(list.categories.first { $0.category.id == categoryID })
            }
        } catch {
            guard !Task.isCancelled else { return }
            switch reading {
            case .waiting, .failed: reading = .failed
            case .read(let counted, _): reading = .read(counted, isOutdated: true)
            case .gone: break
            }
        }
    }

    func readAgain() {
        reading = .waiting
        readAttempt += 1
    }

    func changeName(to typed: String) {
        guard typed != edited?.name else { return }
        touch { $0.name = typed }
    }

    func pick(_ icon: CategoryIcon) {
        guard icon.id != edited?.iconID else { return }
        touch { $0.iconID = icon.id }
    }

    func pick(_ color: CategoryColor) {
        guard color.rawValue != edited?.colorID else { return }
        touch { $0.colorID = color.rawValue }
    }

    func create() async -> CoreDomain.Category? {
        guard acceptsTaps, let edited, edited.stored == nil, edited.canSave else { return nil }
        let draft = CategoryDraft(
            name: edited.name, iconID: edited.iconID, colorID: edited.colorID, type: edited.type)
        return await write(failingAs: .saveFailed) { [repository] () throws(DomainError) in
            try await repository.add(draft)
        }
    }

    func save() async -> Bool {
        guard acceptsTaps, let edited, let stored = edited.stored, edited.canSave else { return false }
        let changes = stored.changes(name: edited.name, iconID: edited.iconID, colorID: edited.colorID)
        let saved: Void? = await write(failingAs: .saveFailed) { [repository] () throws(DomainError) in
            try await repository.edit(stored.id, with: changes)
        }
        return saved != nil
    }

    func delete() async -> CoreDomain.Category? {
        guard acceptsTaps, let stored = edited?.stored else { return nil }
        return await write(failingAs: .deleteFailed) { [repository] () throws(DomainError) in
            try await repository.delete(stored.id)
            return stored
        }
    }

    func deletionClosed() {
        if answer == .deleteFailed { lastTry = .none }
    }

    private func touch(_ change: (inout TouchedValues) -> Void) {
        guard acceptsTaps, edited != nil else { return }
        change(&touched)
        lastTry = .none
    }

    private func receive(_ counted: CountedCategory?) {
        guard let counted else {
            reading = .gone(shown)
            return
        }
        switch reading {
        case .waiting, .failed: break
        case .read(let previous, _): touched.follow(from: previous.category, to: counted.category)
        case .gone: touched = TouchedValues()
        }
        reading = .read(counted, isOutdated: false)
    }

    private var shown: CountedCategory? {
        switch reading {
        case .read(let counted, _): counted
        case .gone(let last): last
        case .waiting, .failed: nil
        }
    }

    private func write<Value>(
        failingAs failure: Answer, _ change: () async throws(DomainError) -> Value
    ) async -> Value? {
        lastTry = .writing
        do {
            let value = try await change()
            lastTry = .done
            return value
        } catch {
            settle(error, as: failure)
            return nil
        }
    }

    private func settle(_ error: DomainError, as failure: Answer) {
        switch error {
        case .categoryNameTaken: lastTry = .refused(.nameTaken)
        case .reservedCategoryName: lastTry = .refused(.nameReserved)
        case .categoryGone:
            lastTry = .none
            reading = .gone(shown)
        default: lastTry = Task.isCancelled ? .none : .refused(failure)
        }
    }
}
