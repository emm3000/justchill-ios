import CoreDomain
import Foundation
import Observation

@Observable
public final class SearchModel {
    enum Phase: Equatable {
        case nothingAsked
        case reading
        case found(FoundMovements, isOutdated: Bool)
        case failed
    }

    struct ReadRequest: Equatable {
        let filter: MovementFilter
        let attempt: Int
    }

    struct CategoryGroup: Equatable {
        let type: MovementType
        let categories: [CoreDomain.Category]
    }

    enum CategoriesPhase: Equatable {
        case reading
        case ready
        case failed
    }

    private enum Answer {
        case found(FoundMovements, isOutdated: Bool)
        case failed(MovementFilter)
    }

    static let pauseAfterTyping = Duration.milliseconds(250)

    var typedText = ""
    private(set) var chosenCategoryIDs: Set<CategoryID> = []
    private(set) var amounts: AmountRange?
    private(set) var categoriesAttempt = 1
    private(set) var failedReads = 0
    private(set) var failedCategoryReads = 0

    private var answer: Answer?
    private var settledFilter: MovementFilter?
    private var attempt = 1
    private var categories = Reading<[CoreDomain.Category]>.waiting
    private var categoryUses = Reading<[CategoryUse]>.waiting
    private var dayStartedAt: Date

    private let movementRepository: any MovementRepository
    private let categoryRepository: any CategoryRepository
    private let clock: any WallClock
    private let timeZone: TimeZone
    private let pause: (Duration) async throws -> Void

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

    var categoriesPhase: CategoriesPhase {
        if categories.hasFailed { return .failed }
        // Past Movements only help to order, so without them the Categories are ready all the same.
        return categories.isWaiting || categoryUses.isWaiting ? .reading : .ready
    }

    var chosenCategories: [CoreDomain.Category] {
        (categories.value ?? []).filter { chosenCategoryIDs.contains($0.id) }
    }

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

    func observeCategories() async {
        if categories.hasFailed { categories = .waiting }
        async let categoriesEnd: Void = followCategories()
        async let categoryUsesEnd: Void = followCategoryUses()
        _ = await (categoriesEnd, categoryUsesEnd)
    }

    func toggle(_ categoryID: CategoryID) {
        if chosenCategoryIDs.remove(categoryID) == nil { chosenCategoryIDs.insert(categoryID) }
    }

    func removeCategories() {
        chosenCategoryIDs = []
    }

    func limitAmounts(from lower: TypedRangeEnd, to upper: TypedRangeEnd) {
        amounts = AmountRange(from: lower.amount, to: upper.amount)
    }

    func removeFilters() {
        chosenCategoryIDs = []
        amounts = nil
    }

    func readAgain() {
        attempt += 1
        if case .failed = answer { answer = nil }
    }

    func readCategoriesAgain() {
        categoriesAttempt += 1
    }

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
            guard !Task.isCancelled, self[keyPath: reading].isWaiting else { return }
            self[keyPath: reading] = .failed
        }
    }
}
