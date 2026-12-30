import CoreDomain
import CoreTesting
import Foundation
import Testing

struct GetFrequentCombosUseCaseTests {
    private let cashAccountID: AccountID = AccountID("cash")
    private let bankAccountID: AccountID = AccountID("bank")
    private let aAccountID: AccountID = AccountID("a")
    private let zAccountID: AccountID = AccountID("z")
    private let groceriesCategoryID: CategoryID = CategoryID("groceries")
    private let taxiCategoryID: CategoryID = CategoryID("taxi")
    private let aCategoryID: CategoryID = CategoryID("a")
    private let zCategoryID: CategoryID = CategoryID("z")

    @Test("yields an empty list when there is no history")
    func emptyWhenNoHistory() async throws {
        let repository: InMemoryMovementRepository = InMemoryMovementRepository()
        let getFrequentCombos: GetFrequentCombosUseCase = try makeUseCase(repository)

        let first: [FrequentCombo] = try await firstValue(of: getFrequentCombos())

        #expect(first.isEmpty)
    }

    @Test(
        "counts a live movement carrying a Category from the start of the day 90 days before today, and excludes the second before it"
    )
    func windowsNinetyDaysByDay() async throws {
        let counted: Movement = try makeMovement(
            "counted",
            occurredAt: OccurredAt(year: 2026, month: 6, day: 24, hour: 0, minute: 0, second: 0),
            accountID: cashAccountID,
            categoryID: groceriesCategoryID
        )
        let excluded: Movement = try makeMovement(
            "excluded",
            occurredAt: OccurredAt(year: 2026, month: 6, day: 23, hour: 23, minute: 59, second: 59),
            accountID: cashAccountID,
            categoryID: groceriesCategoryID
        )
        let repository: InMemoryMovementRepository = InMemoryMovementRepository(movements: [counted, excluded])
        let getFrequentCombos: GetFrequentCombosUseCase = try makeUseCase(repository)

        let combos: [FrequentCombo] = try await firstValue(of: getFrequentCombos())

        #expect(combos == [FrequentCombo(accountID: cashAccountID, categoryID: groceriesCategoryID, type: .spend)])
    }

    @Test("never forms a combo from an Uncategorized movement")
    func skipsUncategorized() async throws {
        let uncategorized: Movement = try makeMovement(
            "uncategorized",
            occurredAt: OccurredAt(year: 2026, month: 9, day: 1, hour: 12, minute: 0, second: 0),
            accountID: cashAccountID,
            categoryID: nil
        )
        let repository: InMemoryMovementRepository = InMemoryMovementRepository(movements: [uncategorized])
        let getFrequentCombos: GetFrequentCombosUseCase = try makeUseCase(repository)

        let combos: [FrequentCombo] = try await firstValue(of: getFrequentCombos())

        #expect(combos.isEmpty)
    }

    @Test("ranks by count first, and by AccountID ascending when counts tie")
    func ranksByCountThenAccountID() async throws {
        let groceriesCash: [Movement] = try [
            makeMovement(
                "g1", occurredAt: OccurredAt(year: 2026, month: 9, day: 1, hour: 9, minute: 0, second: 0),
                accountID: cashAccountID, categoryID: groceriesCategoryID),
            makeMovement(
                "g2", occurredAt: OccurredAt(year: 2026, month: 9, day: 5, hour: 9, minute: 0, second: 0),
                accountID: cashAccountID, categoryID: groceriesCategoryID),
        ]
        let taxiCash: Movement = try makeMovement(
            "t1",
            occurredAt: OccurredAt(year: 2026, month: 9, day: 10, hour: 9, minute: 0, second: 0),
            accountID: cashAccountID,
            categoryID: taxiCategoryID
        )
        let groceriesBank: Movement = try makeMovement(
            "g3",
            occurredAt: OccurredAt(year: 2026, month: 9, day: 10, hour: 9, minute: 0, second: 0),
            accountID: bankAccountID,
            categoryID: groceriesCategoryID
        )
        let repository: InMemoryMovementRepository = InMemoryMovementRepository(
            movements: groceriesCash + [taxiCash, groceriesBank])
        let getFrequentCombos: GetFrequentCombosUseCase = try makeUseCase(repository)

        let combos: [FrequentCombo] = try await firstValue(of: getFrequentCombos())

        #expect(
            combos == [
                FrequentCombo(accountID: cashAccountID, categoryID: groceriesCategoryID, type: .spend),
                FrequentCombo(accountID: bankAccountID, categoryID: groceriesCategoryID, type: .spend),
                FrequentCombo(accountID: cashAccountID, categoryID: taxiCategoryID, type: .spend),
            ])
    }

    @Test("ranks by latest occurredAt descending when counts tie, ahead of AccountID")
    func ranksByRecencyBeforeAccountID() async throws {
        let laterAccountZ: Movement = try makeMovement(
            "later",
            occurredAt: OccurredAt(year: 2026, month: 9, day: 20, hour: 9, minute: 0, second: 0),
            accountID: zAccountID,
            categoryID: groceriesCategoryID
        )
        let earlierAccountA: Movement = try makeMovement(
            "earlier",
            occurredAt: OccurredAt(year: 2026, month: 9, day: 5, hour: 9, minute: 0, second: 0),
            accountID: aAccountID,
            categoryID: groceriesCategoryID
        )
        let repository: InMemoryMovementRepository = InMemoryMovementRepository(movements: [
            laterAccountZ, earlierAccountA,
        ])
        let getFrequentCombos: GetFrequentCombosUseCase = try makeUseCase(repository)

        let combos: [FrequentCombo] = try await firstValue(of: getFrequentCombos())

        #expect(
            combos == [
                FrequentCombo(accountID: zAccountID, categoryID: groceriesCategoryID, type: .spend),
                FrequentCombo(accountID: aAccountID, categoryID: groceriesCategoryID, type: .spend),
            ])
    }

    @Test("ranks by CategoryID ascending when count and latest occurredAt tie on the same Account, ahead of type")
    func ranksByCategoryIDBeforeType() async throws {
        let sameInstant: OccurredAt = try OccurredAt(year: 2026, month: 9, day: 10, hour: 9, minute: 0, second: 0)
        let earlyCategorySpend: Movement = try makeMovement(
            "early-category",
            occurredAt: sameInstant,
            accountID: cashAccountID,
            categoryID: aCategoryID,
            type: .spend
        )
        let lateCategoryIncome: Movement = try makeMovement(
            "late-category",
            occurredAt: sameInstant,
            accountID: cashAccountID,
            categoryID: zCategoryID,
            type: .income
        )
        let repository: InMemoryMovementRepository = InMemoryMovementRepository(movements: [
            earlyCategorySpend, lateCategoryIncome,
        ])
        let getFrequentCombos: GetFrequentCombosUseCase = try makeUseCase(repository)

        let combos: [FrequentCombo] = try await firstValue(of: getFrequentCombos())

        #expect(
            combos == [
                FrequentCombo(accountID: cashAccountID, categoryID: aCategoryID, type: .spend),
                FrequentCombo(accountID: cashAccountID, categoryID: zCategoryID, type: .income),
            ])
    }

    @Test("ranks by type raw value ascending when count, latest occurredAt, AccountID and CategoryID all tie")
    func ranksByTypeAsTheLastTieBreak() async throws {
        let sameInstant: OccurredAt = try OccurredAt(year: 2026, month: 9, day: 10, hour: 9, minute: 0, second: 0)
        let spend: Movement = try makeMovement(
            "spend",
            occurredAt: sameInstant,
            accountID: cashAccountID,
            categoryID: groceriesCategoryID,
            type: .spend
        )
        let income: Movement = try makeMovement(
            "income",
            occurredAt: sameInstant,
            accountID: cashAccountID,
            categoryID: groceriesCategoryID,
            type: .income
        )
        let repository: InMemoryMovementRepository = InMemoryMovementRepository(movements: [spend, income])
        let getFrequentCombos: GetFrequentCombosUseCase = try makeUseCase(repository)

        let combos: [FrequentCombo] = try await firstValue(of: getFrequentCombos())

        #expect(
            combos == [
                FrequentCombo(accountID: cashAccountID, categoryID: groceriesCategoryID, type: .income),
                FrequentCombo(accountID: cashAccountID, categoryID: groceriesCategoryID, type: .spend),
            ])
    }

    @Test("yields again after a Movement is created")
    func yieldsAgainAfterCreate() async throws {
        let repository: InMemoryMovementRepository = InMemoryMovementRepository()
        let getFrequentCombos: GetFrequentCombosUseCase = try makeUseCase(repository)
        var iterator: any AsyncIteratorProtocol<[FrequentCombo], DomainError> = getFrequentCombos().makeAsyncIterator()
        var recorded: [[FrequentCombo]] = []

        recorded.append(try #require(try await iterator.next(isolation: #isolation)))
        try await repository.create(
            makeMovement(
                "lunch",
                occurredAt: OccurredAt(year: 2026, month: 9, day: 20, hour: 12, minute: 0, second: 0),
                accountID: cashAccountID,
                categoryID: groceriesCategoryID
            ))
        recorded.append(try #require(try await iterator.next(isolation: #isolation)))

        #expect(
            recorded == [[], [FrequentCombo(accountID: cashAccountID, categoryID: groceriesCategoryID, type: .spend)]])
    }

    private func makeUseCase(_ repository: InMemoryMovementRepository) throws -> GetFrequentCombosUseCase {
        GetFrequentCombosUseCase(
            movements: repository,
            clock: try FixedClock("2026-09-22T17:00:00Z"),
            zone: try TimeZone.fixture("America/Lima")
        )
    }

    private func makeMovement(
        _ id: String,
        occurredAt: OccurredAt,
        accountID: AccountID,
        categoryID: CategoryID?,
        type: MovementType = .spend
    ) throws -> Movement {
        Movement(
            id: MovementID(id),
            MovementInsert(
                type: type,
                amount: try Amount(cents: 1_000),
                description: "",
                occurredAt: occurredAt,
                accountID: accountID,
                categoryID: categoryID
            )
        )
    }

    private func firstValue(of sequence: any AsyncSequence<[FrequentCombo], DomainError>) async throws
        -> [FrequentCombo]
    {
        var iterator: any AsyncIteratorProtocol<[FrequentCombo], DomainError> = sequence.makeAsyncIterator()
        return try #require(try await iterator.next(isolation: #isolation))
    }
}
