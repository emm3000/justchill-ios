import CoreDomain
import CoreUI
import Foundation
import Observation

/// Types one Movement and saves it. `docs/product/amount-pad.md`.
@Observable
public final class AmountPadModel: NoteEditing {
    enum Phase: Equatable {
        case reading
        /// The Categories that get a place, most useful first.
        case ready([CoreDomain.Category])
        case failed
    }

    enum Prompt: Equatable {
        case askAmount
        case missingAmount
        case askCategory
        /// On the pad that "Deshacer" brought back.
        case askCategoryAgain
        case saveFailed
        case missingAccount
        case alreadyNoted
    }

    /// What came of the last tap that tried to save.
    private enum LastTap {
        case none
        case withoutAmount
        case withoutAccount
        case saving
        case failed
        case saved
    }

    /// Three rows of four, less the place of "Más".
    private static let roomForCategories = 11

    private var unsaved: UnsavedMovement {
        didSet {
            if unsaved != oldValue { keep() }
        }
    }
    /// Only its text comes back with the pad: that some text was refused does not.
    private var typedNote: TypedNote {
        didSet { unsaved.noteText = typedNote.text }
    }

    private var accounts = LiveList<Account>()
    private var categories = LiveList<CoreDomain.Category>()
    private var categoryUses = Reading<[CategoryUse]>.waiting
    private var lastUsedAccountID = Reading<AccountID?>.waiting
    private var lastTap = LastTap.none
    private var suggestionTaps = SuggestionTaps()
    /// The choice on screen has its suggestion. Until it is gone its rows can move under a second tap.
    private var hasTakenSuggestion = false
    /// How many times an Account was picked: one that takes long to be added gives way to a later pick.
    private var picks = 0
    /// A save can end after the pad was closed. Nothing it changes brings the pad back.
    private var isClosed = false
    /// When the pad opened or the day last changed: what "today" and the order are read from.
    private var dayStartedAt: Date

    private let accountRepository: any AccountRepository
    private let categoryRepository: any CategoryRepository
    private let movementRepository: any MovementRepository
    private let unsavedStore: UnsavedMovementStore
    private let clock: any WallClock
    let timeZone: TimeZone

    /// Starts with `undone`, the Movement that "Deshacer" took back, or else with what the store holds.
    /// It writes nothing there: SwiftUI also builds models that no screen uses.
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

    /// Every Category of the type, in the pad's order: what "Más" lists.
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

    /// In the order they were created.
    var allAccounts: [Account] {
        accounts.elements ?? []
    }

    /// The ones to add with a tap.
    var suggestions: [AccountSuggestion] {
        allAccounts.missingSuggestions.map {
            AccountSuggestion(account: $0, isTapped: suggestionTaps.tapped.contains($0))
        }
    }

    /// The last tap on a suggestion added nothing.
    var hasAddFailed: Bool {
        suggestionTaps.hasFailed
    }

    /// The Account a tap would save to.
    var account: Account? {
        allAccounts.startingAccount(picked: unsaved.pickedAccountID, lastUsed: lastUsedAccountID.value.flatMap { $0 })
    }

    var today: Day {
        Day(dayStartedAt, in: timeZone)
    }

    /// The day a tap would save on.
    var day: Day {
        unsaved.pickedDay ?? today
    }

    /// Where the date picker opens.
    var dayAsDate: Date {
        day.noon(in: timeZone)
    }

    /// The date picker offers nothing after it.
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

    /// One save per pad: false while it runs, and after it until the pad is gone.
    var acceptsTaps: Bool {
        lastTap != .saving && lastTap != .saved
    }

    /// Reads until the screen leaves. Called again after a failure, it reads everything again.
    func observe() async {
        if accounts.reading.hasFailed { accounts.reading = .waiting }
        if categories.reading.hasFailed { categories.reading = .waiting }
        async let accountsEnd: Void = followAccounts()
        async let categoriesEnd: Void = followCategories()
        async let categoryUsesEnd: Void = followCategoryUses()
        async let lastUsedAccountEnd: Void = followLastUsedAccount()
        _ = await (accountsEnd, categoriesEnd, categoryUsesEnd, lastUsedAccountEnd)
    }

    /// Called when the pad opens, so that an untouched one comes back too. Every change is kept by itself, until a
    /// save ends well: the note can still be closed after it.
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

    /// Adds an Account and picks it. One for each time the choice opens: nil when the tap did nothing.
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

    /// The choice of the Account is gone, and what it said goes with it.
    func accountChoiceClosed() {
        suggestionTaps.forgetFailure()
        hasTakenSuggestion = false
    }

    /// The form added `account`.
    func pickAdded(_ account: Account) {
        accounts.add(account)
        pick(account.id)
    }

    /// What the page of a new Category opens with. `name` comes from the search, or is nil.
    func newCategory(named name: String?) -> NewCategory {
        let amount = typedAmount.amount
        return NewCategory(type: CategoryType(for: type), name: name, amount: amount > .zero ? amount : nil)
    }

    /// The name a new Category would have, from the word searched in "Más". Nil when it cannot be created.
    func newName(from word: String) -> String? {
        categories.elements?.name(fromSearch: word, type: CategoryType(for: type))
    }

    /// Acts as a tap on a Category that was just created. It stays, also when the Movement is not saved.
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

    /// The Movement this tap saved, or nil when it saved nothing. A nil Category is "sin categoría".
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
            // A read that fails after another leaves the pad as it was.
            guard !Task.isCancelled, self[keyPath: reading].isWaiting else { return }
            self[keyPath: reading] = .failed
        }
    }
}
