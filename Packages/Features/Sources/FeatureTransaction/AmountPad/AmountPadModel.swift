import CoreDomain
import CoreUI
import Foundation
import Observation

@Observable
public final class AmountPadModel: NoteEditing {
    enum Phase: Equatable {
        case reading
        case ready([CoreDomain.Category])
        case failed
    }

    enum Prompt: Equatable {
        case askAmount
        case missingAmount
        case askCategory
        case askCategoryAgain
        case saveFailed
        case missingAccount
        case alreadyNoted
    }

    private enum LastTap {
        case none
        case withoutAmount
        case withoutAccount
        case saving
        case failed
        case saved
    }

    // Three rows of four, less the place of "Más".
    private static let roomForCategories = 11

    private var unsaved: UnsavedMovement {
        didSet {
            if unsaved != oldValue { keep() }
        }
    }
    private var typedNote: TypedNote {
        didSet { unsaved.noteText = typedNote.text }
    }

    private var accounts = LiveList<Account>()
    private var categories = LiveList<CoreDomain.Category>()
    private var categoryUses = Reading<[CategoryUse]>.waiting
    private var lastUsedAccountID = Reading<AccountID?>.waiting
    private var lastTap = LastTap.none
    private var suggestionTaps = SuggestionTaps()
    // Until the choice on screen is gone its rows can move under a second tap, so it takes only one.
    private var hasTakenSuggestion = false
    private var picks = 0
    private var isClosed = false
    private var dayStartedAt: Date

    private let accountRepository: any AccountRepository
    private let categoryRepository: any CategoryRepository
    private let movementRepository: any MovementRepository
    private let unsavedStore: UnsavedMovementStore
    private let clock: any WallClock
    let timeZone: TimeZone

    public init(
        undone: Movement? = nil,
        accounts: any AccountRepository,
        categories: any CategoryRepository,
        movements: any MovementRepository,
        unsavedStore: UnsavedMovementStore,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        accountRepository = accounts
        categoryRepository = categories
        movementRepository = movements
        self.unsavedStore = unsavedStore
        // Nothing is written to the store here: SwiftUI also builds models that no screen uses.
        let unsaved = undone.map { UnsavedMovement(undone: $0) } ?? unsavedStore.load() ?? UnsavedMovement()
        self.unsaved = unsaved
        typedNote = TypedNote(unsaved.noteText)
        self.clock = clock
        self.timeZone = timeZone
        dayStartedAt = clock.now
    }

    var type: MovementType {
        unsaved.type
    }

    var typedAmount: TypedAmount {
        unsaved.typedAmount
    }

    public var noteText: String {
        typedNote.text
    }

    public var isNoteRefused: Bool {
        typedNote.isRefused
    }

    var allCategories: [CoreDomain.Category] {
        // Past Movements only help to order. Without them the pad opens all the same.
        (categories.elements ?? [])
            .inPadOrder(of: CategoryType(for: type), uses: categoryUses.value ?? [], now: dayStartedAt, in: timeZone)
    }

    var phase: Phase {
        if accounts.reading.hasFailed || categories.reading.hasFailed { return .failed }
        guard accounts.elements != nil, categories.elements != nil,
            !categoryUses.isWaiting, !lastUsedAccountID.isWaiting
        else { return .reading }
        return .ready(allCategories.inPadPlaces(room: Self.roomForCategories, uses: categoryUses.value ?? []))
    }

    var allAccounts: [Account] {
        accounts.elements ?? []
    }

    var suggestions: [AccountSuggestion] {
        allAccounts.missingSuggestions.map {
            AccountSuggestion(account: $0, isTapped: suggestionTaps.tapped.contains($0))
        }
    }

    var hasAddFailed: Bool {
        suggestionTaps.hasFailed
    }

    var account: Account? {
        allAccounts.startingAccount(picked: unsaved.pickedAccountID, lastUsed: lastUsedAccountID.value.flatMap { $0 })
    }

    var today: Day {
        Day(dayStartedAt, in: timeZone)
    }

    var day: Day {
        unsaved.pickedDay ?? today
    }

    var dayAsDate: Date {
        day.noon(in: timeZone)
    }

    var latestDate: Date {
        clock.now
    }

    var prompt: Prompt {
        guard typedAmount.amount > .zero else {
            return lastTap == .withoutAmount ? .missingAmount : .askAmount
        }
        if unsaved.isAlreadyNoted { return .alreadyNoted }
        if lastTap == .failed { return .saveFailed }
        if lastTap == .withoutAccount, account == nil { return .missingAccount }
        return unsaved.undoneOccurredAt == nil ? .askCategory : .askCategoryAgain
    }

    var acceptsTaps: Bool {
        lastTap != .saving && lastTap != .saved
    }

    func observe() async {
        if accounts.reading.hasFailed { accounts.reading = .waiting }
        if categories.reading.hasFailed { categories.reading = .waiting }
        async let accountsEnd: Void = followAccounts()
        async let categoriesEnd: Void = followCategories()
        async let categoryUsesEnd: Void = followCategoryUses()
        async let lastUsedAccountEnd: Void = followLastUsedAccount()
        _ = await (accountsEnd, categoriesEnd, categoryUsesEnd, lastUsedAccountEnd)
    }

    func keep() {
        guard !isClosed, lastTap != .saved else { return }
        unsavedStore.keep(unsaved)
    }

    func close() {
        isClosed = true
        // A pad that saved has forgotten already, and by now the one that "Deshacer" brought back may be kept there.
        guard lastTap != .saved else { return }
        unsavedStore.forget()
    }

    func dayChanged() {
        dayStartedAt = clock.now
    }

    func change(to type: MovementType) {
        guard acceptsTaps else { return }
        unsaved.type = type
    }

    func pick(_ accountID: AccountID) {
        guard acceptsTaps else { return }
        picks += 1
        unsaved.pickedAccountID = accountID
    }

    func add(_ suggestion: SuggestedAccount) async -> SuggestionOutcome? {
        guard acceptsTaps, !hasTakenSuggestion, !suggestionTaps.isAdding, suggestionTaps.start(suggestion)
        else { return nil }
        hasTakenSuggestion = true
        let picksBefore = picks
        let outcome = await accountRepository.add(suggestion)
        suggestionTaps.finish(suggestion, as: outcome)
        // On the pad it is one more Account, and nothing marks it as just added.
        suggestionTaps.forgetAdded()
        if case .added(let account) = outcome {
            accounts.add(account)
            if picks == picksBefore { pick(account.id) }
        } else {
            hasTakenSuggestion = false
        }
        return outcome
    }

    func accountChoiceClosed() {
        suggestionTaps.forgetFailure()
        hasTakenSuggestion = false
    }

    func pickAdded(_ account: Account) {
        accounts.add(account)
        pick(account.id)
    }

    func newCategory(named name: String?) -> NewCategory {
        let amount = typedAmount.amount
        return NewCategory(type: CategoryType(for: type), name: name, amount: amount > .zero ? amount : nil)
    }

    func newName(from word: String) -> String? {
        categories.elements?.name(fromSearch: word, type: CategoryType(for: type))
    }

    func save(inCreated category: CoreDomain.Category) async -> Movement? {
        categories.add(category)
        return await save(in: category.id)
    }

    func pickDay(_ day: Day) {
        guard acceptsTaps else { return }
        unsaved.pickedDay = day
    }

    public func changeNote(to text: String) {
        guard acceptsTaps else { return }
        typedNote.change(to: text)
    }

    public func closeNote() {
        typedNote.close()
    }

    func enter(_ digit: Digit) {
        edit { $0.enter(digit) }
    }

    func enterDecimalPoint() {
        edit { $0.enterDecimalPoint() }
    }

    func deleteLast() {
        edit { $0.deleteLast() }
    }

    func clear() {
        edit { $0.clear() }
    }

    func save(in categoryID: CategoryID?) async -> Movement? {
        guard acceptsTaps else { return nil }
        guard typedAmount.amount > .zero else {
            lastTap = .withoutAmount
            return nil
        }
        guard !unsaved.isAlreadyNoted else { return nil }
        guard let account else {
            lastTap = .withoutAccount
            return nil
        }
        lastTap = .saving
        let draft = MovementDraft(
            id: unsaved.movementID,
            type: type,
            amount: typedAmount.amount,
            accountID: account.id,
            categoryID: categoryID,
            note: typedNote.note,
            day: unsaved.pickedDay,
            undoneOccurredAt: unsaved.undoneOccurredAt
        )
        do {
            let movement = try Movement(recording: draft, now: clock.now, in: timeZone)
            try await movementRepository.add(movement)
            lastTap = .saved
            unsavedStore.forget()
            return movement
        } catch .alreadyNoted {
            lastTap = .none
            unsaved.markAlreadyNoted()
            return nil
        } catch {
            lastTap = Task.isCancelled ? .none : .failed
            return nil
        }
    }

    private func edit(_ change: (inout TypedAmount) -> Void) {
        guard acceptsTaps else { return }
        unsaved.edit(change)
        if lastTap == .withoutAmount, typedAmount.amount > .zero {
            lastTap = .none
        }
    }

    private func followAccounts() async {
        await follow(accountRepository.accounts, into: \.accounts.reading)
    }

    private func followCategories() async {
        await follow(categoryRepository.categories, into: \.categories.reading)
    }

    private func followCategoryUses() async {
        await follow(movementRepository.categoryUses, into: \.categoryUses)
    }

    private func followLastUsedAccount() async {
        await follow(movementRepository.lastUsedAccountID, into: \.lastUsedAccountID)
    }

    private func follow<Value: Sendable>(
        _ values: any AsyncSequence<Value, DomainError>,
        into reading: ReferenceWritableKeyPath<AmountPadModel, Reading<Value>>
    ) async {
        do {
            for try await value in values {
                self[keyPath: reading] = .read(value)
            }
        } catch {
            guard !Task.isCancelled, self[keyPath: reading].isWaiting else { return }
            self[keyPath: reading] = .failed
        }
    }
}
