#if DEBUG
import CoreDomain
import CoreTesting
import Foundation

/// The Categories of the worked examples in `docs/product/categories.md`, for the previews.
enum PreviewCategories {
    static let food = make("Comida", iconID: "food", colorID: "orange")
    static let transport = make("Transporte", iconID: "car", colorID: "blue")
    static let pets = make("Mascotas", iconID: "pets", colorID: "teal")
    static let salary = make("Sueldo", iconID: "salary", colorID: "green", type: .income)
    static let longName = make(
        "Regalos y celebraciones de toda la familia de mi hermana", iconID: "party", colorID: "purple")
    /// Only a copy made by a newer app brings one.
    static let unknownIcon = make("Viajes al espacio", iconID: "spaceship", colorID: "teal")

    static func repository(
        _ categories: [CoreDomain.Category] = [food, transport, pets, salary],
        uncategorizedSpends: Int = 3,
        writeFailure: DomainError? = nil,
        readFailure: DomainError? = nil,
        writeGate: AsyncStream<Void>? = nil,
        withholdsReads: Bool = false
    ) -> InMemoryCategoryRepository {
        InMemoryCategoryRepository(
            categories: categories,
            clock: FixedClock(now: Date(timeIntervalSince1970: 0)),
            movementCounts: [food.id: 1_399, transport.id: 80, salary.id: 1],
            uncategorizedSpends: uncategorizedSpends,
            writeFailure: writeFailure,
            readFailure: readFailure,
            writeGate: writeGate,
            withholdsReads: withholdsReads
        )
    }

    private static func make(
        _ name: String, iconID: String, colorID: String, type: CategoryType = .spend
    ) -> CoreDomain.Category {
        CoreDomain.Category(
            id: CategoryID(name), name: name, iconID: iconID, colorID: colorID, type: type,
            createdAt: Date(timeIntervalSince1970: 0))
    }
}
#endif
