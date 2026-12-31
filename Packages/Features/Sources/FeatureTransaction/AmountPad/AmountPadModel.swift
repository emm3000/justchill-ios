import CoreDomain
import Foundation
import Observation

/// Types one Movement and saves it. `docs/product/amount-pad.md`.
@Observable
public final class AmountPadModel {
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
    private(set) var isNoteRefused = false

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
    let zone: TimeZone

    /// Starts with what the store holds. It writes nothing there: SwiftUI also builds models that no screen uses.
    public init(
        accounts: any AccountRepository,
        categories: any CategoryRepository,
        movements: any MovementRepository,
        unsavedStore: UnsavedMovementStore,
        clock: any WallClock,
        zone: TimeZone
    ) {
        accountRepository = accounts
        categoryRepository = categories
        movementRepository = movements
        self.unsavedStore = unsavedStore
        unsaved = unsavedStore.load() ?? UnsavedMovement()
        self.clock = clock
        self.zone = zone
        dayStartedAt = clock.now
    }

    var type: MovementType {
        unsaved.type
    }

    var typedAmount: TypedAmount {
        unsaved.typedAmount
    }

    var noteText: String {
        unsaved.noteText
    }

    /// Every Category of the type, in the pad's order: what "Más" lists.
    var allCategories: [CoreDomain.Category] {
        // Past Movements only help to order. Without them the pad opens all the same.
        (categories.value ?? [])
            .inPadOrder(of: CategoryType(for: type), uses: categoryUses.value ?? [], now: dayStartedAt, in: zone)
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
        Day(dayStartedAt, in: zone)
    }

    var yesterday: Day {
        today.previous
    }

    /// The day a tap would save on.
    var day: Day {
        unsaved.pickedDay ?? today
    }

    /// Where the date picker opens.
    var dayAsDate: Date {
        let components = DateComponents(year: day.month.year, month: day.month.number, day: day.number, hour: 12)
        return calendar.date(from: components) ?? dayStartedAt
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
        return lastTap == .failed ? .saveFailed : .askCategory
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

    /// Called when the pad opens, so that an untouched one comes back too. Every change is kept by itself.
    func keep() {
        guard !isClosed else { return }
        unsavedStore.keep(unsaved)
    }

    func close() {
        isClosed = true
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

    /// Text that does not fit is refused whole.
    func changeNote(to text: String) {
        // A refused field is put back to the old text, and the refusal has to outlive that.
        guard acceptsTaps, text != noteText else { return }
        isNoteRefused = Note(text) == nil
        guard !isNoteRefused else { return }
        unsaved.noteText = text
    }

    func closeNote() {
        unsaved.noteText = note.text
        isNoteRefused = false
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
            note: note,
            day: unsaved.pickedDay
        )
        do {
            let movement = try Movement(recording: draft, now: clock.now, in: zone)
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

    private var note: Note {
        Note(noteText) ?? .none
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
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

/// One of the things the pad reads.
private enum Reading<Value> {
    case waiting
    case read(Value)
    case failed

    var value: Value? {
        if case .read(let value) = self { value } else { nil }
    }

    var isWaiting: Bool {
        if case .waiting = self { true } else { false }
    }

    var hasFailed: Bool {
        if case .failed = self { true } else { false }
    }
}
