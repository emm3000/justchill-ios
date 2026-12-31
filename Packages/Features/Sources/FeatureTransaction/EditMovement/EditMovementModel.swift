import CoreDomain
import CoreUI
import Foundation
import Observation

/// Shows one stored Movement, collects what the person changes in it, and saves or deletes it.
/// `docs/product/edit-movement.md`.
@Observable
public final class EditMovementModel: NoteEditing {
    enum Phase: Equatable {
        case loading
        case loaded(EditedMovement)
        /// It was deleted, or a copy that did not have it was brought back.
        case gone
        case failed
    }

    /// What the line above the buttons says.
    enum Answer: Equatable {
        case dayNotReached
        case saveFailed
        case deleteFailed
        case missingAccount
        /// There is no live Account to pick.
        case noAccounts
    }

    /// The Categories of one type that the search found.
    struct CategoryGroup: Equatable {
        let type: MovementType
        let categories: [CoreDomain.Category]
    }

    /// What came of the last try to save or to delete.
    private enum LastTry: Equatable {
        case none
        case saving
        case deleting
        case failed(Answer)
        case done
    }

    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1
    public private(set) var isNoteRefused = false

    private(set) var storedMovement = Reading<Movement?>.waiting
    private var accounts = LiveList<Account>()
    private var categories = LiveList<CoreDomain.Category>()
    private var categoryUses = Reading<[CategoryUse]>.waiting
    /// A read failed after another that did not. The next thing the person does reads again.
    private(set) var isOutdated = false
    /// Only what differs from the stored Movement.
    private var change = MovementChange()
    /// As typed: the spaces at its ends stay until the note is closed. Nil when nobody has typed.
    private var typedNote: String?
    private var lastTry = LastTry.none
    /// When the page opened or the day last changed: what "today" is read from.
    private var dayStartedAt: Date

    private let movementID: MovementID
    private let movementRepository: any MovementRepository
    private let accountRepository: any AccountRepository
    private let categoryRepository: any CategoryRepository
    private let clock: any WallClock
    let timeZone: TimeZone

    public init(
        movementID: MovementID,
        movements: any MovementRepository,
        accounts: any AccountRepository,
        categories: any CategoryRepository,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.movementID = movementID
        movementRepository = movements
        accountRepository = accounts
        categoryRepository = categories
        self.clock = clock
        self.timeZone = timeZone
        dayStartedAt = clock.now
    }

    var phase: Phase {
        if storedMovement.hasFailed || accounts.reading.hasFailed || categories.reading.hasFailed { return .failed }
        guard isWholeRead else { return .loading }
        return edited.map { .loaded($0) } ?? .gone
    }

    /// Only when `phase` is `.loaded`. Without the Accounts or the Categories the page would show and name wrong things.
    var edited: EditedMovement? {
        guard isWholeRead, let movement = stored?.changed(by: change) else { return nil }
        return EditedMovement(
            movement: movement,
            category: liveCategory(movement.categoryID),
            account: allAccounts.first { $0.id == movement.accountID }
        )
    }

    /// In the order they were created.
    var allAccounts: [Account] {
        accounts.elements ?? []
    }

    var hasChanges: Bool {
        !change.isEmpty
    }

    var canSave: Bool {
        hasChanges && edited?.account != nil
    }

    /// False while it saves or deletes, and after it until the page is gone.
    var acceptsTaps: Bool {
        switch lastTry {
        case .none, .failed: true
        case .saving, .deleting, .done: false
        }
    }

    var answer: Answer? {
        if case .failed(let answer) = lastTry { return answer }
        guard hasChanges, let edited, edited.account == nil else { return nil }
        return allAccounts.isEmpty ? .noAccounts : .missingAccount
    }

    var splitOffer: SplitOffer? {
        guard case .loaded(let edited) = phase, stored?.type == .spend, edited.movement.type == .spend else {
            return nil
        }
        return hasChanges ? .afterSaving : .ready
    }

    var canSplit: Bool {
        splitOffer == .ready && acceptsTaps
    }

    public var noteText: String {
        typedNote ?? edited?.movement.description.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    var today: Day {
        Day(dayStartedAt, in: timeZone)
    }

    /// The date picker offers nothing after it.
    var latestDate: Date {
        clock.now
    }

    /// Where the date picker opens. A Movement dated after today opens it on today.
    var pickedDate: Date {
        guard let edited else { return latestDate }
        return min(Day(edited.movement.occurredAt).noon(in: timeZone), latestDate)
    }

    /// Those of the type on the page first, each group in the pad's order. That one is always there, because a new
    /// Category goes in it. The other is left out with none.
    func categoryGroups(matching word: String) -> [CategoryGroup] {
        let types: [MovementType] = typeOnPage == .income ? [.income, .spend] : [.spend, .income]
        return types.compactMap { type in
            let found = (categories.elements ?? [])
                .inPadOrder(
                    of: CategoryType(for: type), uses: categoryUses.value ?? [], now: dayStartedAt, in: timeZone
                )
                .matching(word)
            return found.isEmpty && type != typeOnPage ? nil : CategoryGroup(type: type, categories: found)
        }
    }

    /// The name a new Category would have, from the word searched. Nil when it cannot be created.
    func newName(from word: String) -> String? {
        categories.elements?.name(fromSearch: word, type: CategoryType(for: typeOnPage))
    }

    /// What the page of a new Category opens with. `name` comes from the search, or is nil.
    func newCategory(named name: String?) -> NewCategory {
        NewCategory(type: CategoryType(for: typeOnPage), name: name, amount: nil)
    }

    /// Reads until the screen leaves.
    func observe() async {
        async let movementEnd: Void = followMovement()
        async let accountsEnd: Void = followAccounts()
        async let categoriesEnd: Void = followCategories()
        async let categoryUsesEnd: Void = followCategoryUses()
        _ = await (movementEnd, accountsEnd, categoriesEnd, categoryUsesEnd)
    }

    /// "Reintentar".
    func readAgain() {
        if storedMovement.hasFailed { storedMovement = .waiting }
        if accounts.reading.hasFailed { accounts.reading = .waiting }
        if categories.reading.hasFailed { categories.reading = .waiting }
        readAttempt += 1
    }

    /// Called with each thing the person does, because a read that failed later is not said.
    func readAgainIfOutdated() {
        guard isOutdated else { return }
        isOutdated = false
        readAttempt += 1
    }

    func dayChanged() {
        dayStartedAt = clock.now
    }

    /// Zero is no Amount: the page keeps the one it had.
    func changeAmount(to amount: Amount) {
        guard amount > .zero else { return }
        edit { $0.amount = amount }
    }

    /// Nil is "sin categoría", which keeps the type on the page.
    func pick(_ category: CoreDomain.Category?) {
        guard let edited else { return }
        let type = category.map { MovementType(for: $0.type) } ?? edited.movement.type
        edit { $0.filing = MovementChange.Filing(type: type, categoryID: category?.id) }
    }

    func pick(_ accountID: AccountID) {
        edit { $0.accountID = accountID }
    }

    /// Picks one that was just created, and saves nothing.
    func pickCreated(_ category: CoreDomain.Category) {
        categories.add(category)
        pick(category)
    }

    /// Picks one that was just added, and saves nothing.
    func pickAdded(_ account: Account) {
        accounts.add(account)
        pick(account.id)
    }

    func pickDay(_ day: Day) {
        edit { $0.day = day }
    }

    /// Text that does not fit is refused whole.
    public func changeNote(to text: String) {
        // A refused field is put back to the old text, and the refusal has to outlive that.
        guard acceptsTaps, text != noteText else { return }
        let note = Note(text, replacing: noteText)
        isNoteRefused = note == nil
        guard let note else { return }
        typedNote = text
        edit { $0.note = note }
    }

    public func closeNote() {
        typedNote = nil
        isNoteRefused = false
    }

    /// "Dejar como estaba".
    func forgetChanges() {
        edit { $0 = MovementChange() }
    }

    /// True when it was saved, and the page has to go.
    func save() async -> Bool {
        guard acceptsTaps, canSave else { return false }
        readAgainIfOutdated()
        lastTry = .saving
        do {
            try await movementRepository.save(change, to: movementID, today: Day(clock.now, in: timeZone))
            lastTry = .done
            return true
        } catch {
            settle(error, as: .saveFailed)
            return false
        }
    }

    /// What was deleted, without the changes on the page, and its Category if it is a live one.
    /// Nil when it was not deleted.
    func delete() async -> (movement: DeletedMovement, category: CoreDomain.Category?)? {
        guard acceptsTaps, edited != nil else { return nil }
        readAgainIfOutdated()
        lastTry = .deleting
        do {
            let deleted = try await movementRepository.delete(movementID)
            lastTry = .done
            return (deleted, liveCategory(deleted.movement.categoryID))
        } catch {
            settle(error, as: .deleteFailed)
            return nil
        }
    }

    private var typeOnPage: MovementType {
        edited?.movement.type ?? .spend
    }

    private var isWholeRead: Bool {
        storedMovement.value != nil && accounts.elements != nil && categories.elements != nil
    }

    private var stored: Movement? {
        storedMovement.value.flatMap { $0 }
    }

    private func liveCategory(_ categoryID: CategoryID?) -> CoreDomain.Category? {
        categories.elements?.first { $0.id == categoryID }
    }

    private func edit(_ edit: (inout MovementChange) -> Void) {
        guard acceptsTaps, let stored else { return }
        readAgainIfOutdated()
        var edited = change
        edit(&edited)
        edited = edited.differing(from: stored)
        guard edited != change else { return }
        change = edited
        lastTry = .none
    }

    private func settle(_ error: DomainError, as answer: Answer) {
        switch error {
        case .movementNotFound:
            lastTry = .none
            receive(nil)
        case .occurredAfterToday:
            lastTry = .failed(.dayNotReached)
        default:
            lastTry = Task.isCancelled ? .none : .failed(answer)
        }
    }

    private func receive(_ movement: Movement?) {
        guard let movement else {
            // Its own delete is read here too, while the page leaves. That is no news to the person.
            guard lastTry != .deleting, lastTry != .done else { return }
            storedMovement = .read(nil)
            change = MovementChange()
            typedNote = nil
            isNoteRefused = false
            lastTry = .none
            return
        }
        storedMovement = .read(movement)
        change = change.differing(from: movement)
    }

    private func receive(_ live: [Account]) {
        accounts.reading = .read(live)
        guard let pickedID = change.accountID, !allAccounts.contains(where: { $0.id == pickedID }) else { return }
        change.accountID = nil
    }

    private func receive(_ live: [CoreDomain.Category]) {
        categories.reading = .read(live)
        guard let pickedID = change.filing?.categoryID, liveCategory(pickedID) == nil else { return }
        change.filing = nil
    }

    private func followMovement() async {
        await follow(movementRepository.movement(movementID), into: \.storedMovement) { receive($0) }
    }

    private func followAccounts() async {
        await follow(accountRepository.accounts, into: \.accounts.reading) { receive($0) }
    }

    private func followCategories() async {
        await follow(categoryRepository.categories, into: \.categories.reading) { receive($0) }
    }

    private func followCategoryUses() async {
        await follow(movementRepository.categoryUses, into: \.categoryUses) { categoryUses = .read($0) }
    }

    private func follow<Value: Sendable>(
        _ values: any AsyncSequence<Value, DomainError>,
        into reading: ReferenceWritableKeyPath<EditMovementModel, Reading<Value>>,
        receive: (Value) -> Void
    ) async {
        do {
            for try await value in values {
                receive(value)
            }
        } catch {
            guard !Task.isCancelled else { return }
            if self[keyPath: reading].isWaiting {
                self[keyPath: reading] = .failed
            } else {
                isOutdated = true
            }
        }
    }
}
