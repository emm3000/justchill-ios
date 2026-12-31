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
        case alreadyNoted
    }

    /// What came of the last tap that tried to save.
    private enum LastTap {
        case none
        case withoutAmount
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

    private var accounts = Reading<[Account]>.waiting
    private var categories = Reading<[CoreDomain.Category]>.waiting
    private var categoryUses = Reading<[CategoryUse]>.waiting
    private var lastUsedAccountID = Reading<AccountID?>.waiting
    private var lastTap = LastTap.none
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
        (categories.value ?? [])
            .inPadOrder(of: CategoryType(for: type), uses: categoryUses.value ?? [], now: dayStartedAt, in: timeZone)
    }

    var phase: Phase {
        if accounts.hasFailed || categories.hasFailed { return .failed }
        guard accounts.value != nil, categories.value != nil,
            !categoryUses.isWaiting, !lastUsedAccountID.isWaiting
        else { return .reading }
        return .ready(allCategories.inPadPlaces(room: Self.roomForCategories, uses: categoryUses.value ?? []))
    }

    /// In the order they were created.
    var allAccounts: [Account] {
        accounts.value ?? []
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
        return unsaved.undoneOccurredAt == nil ? .askCategory : .askCategoryAgain
    }

    /// One save per pad: false while it runs, and after it until the pad is gone.
    var acceptsTaps: Bool {
        lastTap != .saving && lastTap != .saved
    }

    /// Reads until the screen leaves. Called again after a failure, it reads everything again.
    func observe() async {
        if accounts.hasFailed { accounts = .waiting }
        if categories.hasFailed { categories = .waiting }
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
        unsaved.pickedAccountID = accountID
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
        guard acceptsTaps, let account else { return nil }
        guard typedAmount.amount > .zero else {
            lastTap = .withoutAmount
            return nil
        }
        guard !unsaved.isAlreadyNoted else { return nil }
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
        await follow(accountRepository.accounts, into: \.accounts)
    }

    private func followCategories() async {
        await follow(categoryRepository.categories, into: \.categories)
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
