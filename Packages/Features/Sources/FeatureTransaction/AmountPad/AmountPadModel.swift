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

    private(set) var type = MovementType.spend
    private(set) var typedAmount = TypedAmount()

    private var accounts = Reading<[Account]>.waiting
    private var categories = Reading<[CoreDomain.Category]>.waiting
    private var categoryUses = Reading<[CategoryUse]>.waiting
    private var lastUsedAccountID = Reading<AccountID?>.waiting
    private var lastTap = LastTap.none
    /// The Month of this moment decides which uses count for the order.
    private var orderedAt: Date

    /// One for the whole pad, so that a save tried again never writes a second Movement.
    private let movementID = MovementID(UUID().uuidString)
    private let accountRepository: any AccountRepository
    private let categoryRepository: any CategoryRepository
    private let movementRepository: any MovementRepository
    private let clock: any WallClock
    private let zone: TimeZone

    public init(
        accounts: any AccountRepository,
        categories: any CategoryRepository,
        movements: any MovementRepository,
        clock: any WallClock,
        zone: TimeZone
    ) {
        accountRepository = accounts
        categoryRepository = categories
        movementRepository = movements
        self.clock = clock
        self.zone = zone
        orderedAt = clock.now
    }

    /// Every Category of the type, in the pad's order: what "Más" lists.
    var allCategories: [CoreDomain.Category] {
        // Past Movements only help to order. Without them the pad opens all the same.
        (categories.value ?? [])
            .inPadOrder(of: CategoryType(for: type), uses: categoryUses.value ?? [], now: orderedAt, in: zone)
    }

    var phase: Phase {
        if accounts.hasFailed || categories.hasFailed { return .failed }
        guard accounts.value != nil, categories.value != nil,
            !categoryUses.isWaiting, !lastUsedAccountID.isWaiting
        else { return .reading }
        return .ready(allCategories.inPadPlaces(room: Self.roomForCategories, uses: categoryUses.value ?? []))
    }

    var prompt: Prompt {
        guard typedAmount.amount > .zero else {
            return lastTap == .withoutAmount ? .missingAmount : .askAmount
        }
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

    func dayChanged() {
        orderedAt = clock.now
    }

    func change(to type: MovementType) {
        guard acceptsTaps else { return }
        self.type = type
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
        lastTap = .saving
        let draft = MovementDraft(
            id: movementID,
            type: type,
            amount: typedAmount.amount,
            accountID: account.id,
            categoryID: categoryID,
            note: .none,
            day: nil
        )
        do {
            let movement = try Movement(recording: draft, now: clock.now, in: zone)
            try await movementRepository.add(movement)
            lastTap = .saved
            return movement
        } catch {
            lastTap = Task.isCancelled ? .none : .failed
            return nil
        }
    }

    private var account: Account? {
        accounts.value?.startingAccount(picked: nil, lastUsed: lastUsedAccountID.value.flatMap { $0 })
    }

    private func edit(_ change: (inout TypedAmount) -> Void) {
        guard acceptsTaps else { return }
        change(&typedAmount)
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
