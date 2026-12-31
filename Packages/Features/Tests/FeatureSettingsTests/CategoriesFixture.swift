import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureSettings

/// The ledger of the worked examples in `docs/product/categories.md`.
struct CategoriesFixture {
    let food = makeCategory("Comida", iconID: "food", colorID: "orange")
    let transport = makeCategory("Transporte", iconID: "car", colorID: "blue")
    let clothes = makeCategory("Ropa", iconID: "clothes", colorID: "pink")
    let hits = makeCategory("Éxitos", iconID: "bonus", colorID: "yellow")
    let salary = makeCategory("Sueldo", iconID: "salary", colorID: "green", type: .income)

    static func makeCategory(
        _ name: String, iconID: String, colorID: String, type: CategoryType = .spend
    ) -> CoreDomain.Category {
        CoreDomain.Category(
            id: CategoryID(name), name: name, iconID: iconID, colorID: colorID, type: type,
            createdAt: Date(timeIntervalSince1970: 0))
    }

    func makeRepository(
        _ categories: [CoreDomain.Category]? = nil,
        uncategorizedSpends: Int = 3,
        writeFailure: DomainError? = nil,
        readFailure: DomainError? = nil,
        writeGate: AsyncStream<Void>? = nil
    ) -> InMemoryCategoryRepository {
        InMemoryCategoryRepository(
            categories: categories ?? [clothes, food, salary, transport, hits],
            clock: FixedClock(now: Date(timeIntervalSince1970: 0)),
            movementCounts: [food.id: 142, transport.id: 80],
            uncategorizedSpends: uncategorizedSpends,
            writeFailure: writeFailure,
            readFailure: readFailure,
            writeGate: writeGate
        )
    }

    /// The page of `category`, already read. The caller cancels the reading.
    func openPage(
        of category: CoreDomain.Category, in categories: InMemoryCategoryRepository
    ) async -> (CategoryFormModel, Task<Void, Never>) {
        let form = CategoryFormModel(for: category.id, categories: categories)
        let reading = Task { await form.observe() }
        await form.wait { $0.phase != .loading }
        return (form, reading)
    }
}
