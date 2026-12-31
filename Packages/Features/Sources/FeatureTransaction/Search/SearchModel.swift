import CoreDomain
import Foundation
import Observation

/// Finds Movements in every Month by a word, Categories and Amounts. `docs/product/search.md`.
@Observable
public final class SearchModel {
    enum Phase: Equatable {
        case nothingAsked
        /// With nothing found before that can stay on screen.
        case reading
        /// What an earlier Filter found stays until the new one is read, and it says which Filter it is of.
        /// Outdated when reading the same Filter again failed.
        case found(FoundMovements, isOutdated: Bool)
        case failed
    }

    /// What `observe()` reads. When it changes, the screen starts `observe()` again.
    struct ReadRequest: Equatable {
        let filter: MovementFilter
        let attempt: Int
    }

    /// The live Categories of one type, in the pad's order.
    struct CategoryGroup: Equatable {
        let type: MovementType
        let categories: [CoreDomain.Category]
    }

    enum CategoriesPhase: Equatable {
        case reading
        case ready
        case failed
    }

    /// The last thing that came of a read.
    private enum Answer {
        case found(FoundMovements, isOutdated: Bool)
        case failed(MovementFilter)
    }

    static let pauseAfterTyping = Duration.milliseconds(250)

    var typedText = ""
    private(set) var chosenCategoryIDs: Set<CategoryID> = []
    private(set) var amounts: AmountRange?
    private(set) var categoriesAttempt = 1
    /// How many reads failed. It tells a try that failed again from the one before, which looks the same.
    private(set) var failedReads = 0
    private(set) var failedCategoryReads = 0

    private var answer: Answer?
    /// The last one that waited its pause or was read, which does not wait again.
    private var settledFilter: MovementFilter?
    private var attempt = 1
    private var categories = Reading<[CoreDomain.Category]>.waiting
    private var categoryUses = Reading<[CategoryUse]>.waiting
    /// When the page opened or the day last changed: what "today" and the pad's order are read from.
    private var dayStartedAt: Date

    private let movementRepository: any MovementRepository
    private let categoryRepository: any CategoryRepository
    private let clock: any WallClock
    private let timeZone: TimeZone
    private let pause: (Duration) async throws -> Void

    /// `pause` waits that long, and throws when its task is cancelled.
    public init(
        movements: any MovementRepository,
        categories: any CategoryRepository,
        clock: any WallClock,
        timeZone: TimeZone,
        pause: @escaping (Duration) async throws -> Void
    ) {
        movementRepository = movements
        categoryRepository = categories
        self.clock = clock
        self.timeZone = timeZone
        self.pause = pause
        dayStartedAt = clock.now
    }

    var today: Day {
        Day(dayStartedAt, in: timeZone)
    }

    var filter: MovementFilter {
        MovementFilter(word: FilterWord(typedText), categoryIDs: chosenCategoryIDs, amounts: amounts)
    }

    var readRequest: ReadRequest {
        ReadRequest(filter: filter, attempt: attempt)
    }

    var phase: Phase {
        let filter = filter
        guard !filter.isEmpty else { return .nothingAsked }
        switch answer {
        case .none: return .reading
        case .found(let found, let isOutdated): return .found(found, isOutdated: isOutdated)
        case .failed(let failedFilter): return failedFilter == filter ? .failed : .reading
        }
    }

    /// Past Movements only help to order, so without them the Categories are ready all the same.
    var categoriesPhase: CategoriesPhase {
        if categories.hasFailed { return .failed }
        return categories.isWaiting || categoryUses.isWaiting ? .reading : .ready
    }

    var chosenCategories: [CoreDomain.Category] {
        (categories.value ?? []).filter { chosenCategoryIDs.contains($0.id) }
    }

    /// The groups that hold what the word finds, Spends first.
    func categoryGroups(matching word: String) -> [CategoryGroup] {
        [MovementType.spend, .income].compactMap { type in
            let found = (categories.value ?? [])
                .inPadOrder(
                    of: CategoryType(for: type), uses: categoryUses.value ?? [], now: dayStartedAt, in: timeZone
                )
                .matching(word)
            return found.isEmpty ? nil : CategoryGroup(type: type, categories: found)
        }
    }

    /// Reads what the Filter finds, and every change in it, until the screen leaves or the request changes.
    func observe() async {
        let request = readRequest
        guard !request.filter.isEmpty else {
            answer = nil
            return
        }
        guard await waitForTyping(request) else { return }
        do {
            for try await found in movementRepository.found(by: request.filter) {
                // The request can change before the screen stops this read.
                guard request == readRequest else { return }
                answer = .found(found, isOutdated: false)
                settledFilter = found.filter
                // A chosen Category that was deleted has left the Filter.
                chosenCategoryIDs = found.filter.categoryIDs
            }
        } catch {
            guard !Task.isCancelled, request == readRequest else { return }
            showFailure(of: request.filter)
        }
    }

    /// Reads the Categories to choose from until the screen leaves.
    func observeCategories() async {
        if categories.hasFailed { categories = .waiting }
        async let categoriesEnd: Void = followCategories()
        async let categoryUsesEnd: Void = followCategoryUses()
        _ = await (categoriesEnd, categoryUsesEnd)
    }

    /// Chooses a Category, or takes it out when it was chosen.
    func toggle(_ categoryID: CategoryID) {
        if chosenCategoryIDs.remove(categoryID) == nil { chosenCategoryIDs.insert(categoryID) }
    }

    func removeCategories() {
        chosenCategoryIDs = []
    }

    func limitAmounts(from lower: TypedRangeEnd, to upper: TypedRangeEnd) {
        amounts = AmountRange(from: lower.amount, to: upper.amount)
    }

    /// The word stays.
    func removeFilters() {
        chosenCategoryIDs = []
        amounts = nil
    }

    /// "Reintentar". What was found stays until the answer comes.
    func readAgain() {
        attempt += 1
        if case .failed = answer { answer = nil }
    }

    func readCategoriesAgain() {
        categoriesAttempt += 1
    }

    /// The day can change while nobody looks, and a read that failed gets another try.
    func comeBack() {
        dayChanged()
        if hasFailed { readAgain() }
        if categories.hasFailed { readCategoriesAgain() }
    }

    func dayChanged() {
        dayStartedAt = clock.now
    }

    private var hasFailed: Bool {
        switch phase {
        case .nothingAsked, .reading: false
        case .found(_, let isOutdated): isOutdated
        case .failed: true
        }
    }

    /// False when something else was asked meanwhile. Only a word waits, so typing quickly reads once.
    private func waitForTyping(_ request: ReadRequest) async -> Bool {
        guard request.filter.word != nil, request.filter != settledFilter else { return true }
        do {
            try await pause(Self.pauseAfterTyping)
        } catch {
            return false
        }
        guard !Task.isCancelled, request == readRequest else { return false }
        settledFilter = request.filter
        return true
    }

    /// A failure never leaves what one Filter found under another.
    private func showFailure(of failedFilter: MovementFilter) {
        failedReads += 1
        if case .found(let found, _) = answer, found.filter == failedFilter {
            answer = .found(found, isOutdated: true)
        } else {
            answer = .failed(failedFilter)
        }
    }

    private func followCategories() async {
        await follow(categoryRepository.categories, into: \.categories)
        if categories.hasFailed { failedCategoryReads += 1 }
    }

    private func followCategoryUses() async {
        await follow(movementRepository.categoryUses, into: \.categoryUses)
    }

    private func follow<Value: Sendable>(
        _ values: any AsyncSequence<Value, DomainError>,
        into reading: ReferenceWritableKeyPath<SearchModel, Reading<Value>>
    ) async {
        do {
            for try await value in values {
                self[keyPath: reading] = .read(value)
            }
        } catch {
            // A read that fails after another leaves what there was.
            guard !Task.isCancelled, self[keyPath: reading].isWaiting else { return }
            self[keyPath: reading] = .failed
        }
    }
}
