import CoreDomain

/// What the app says after a save: "Guardaste S/ 18.00 en Comida".
public struct SavedText: Equatable, Sendable {
    public let text: String

    public init(_ movement: Movement, in category: Category) {
        text = "Guardaste \(MoneyText(movement.amount).text) en \(category.name)"
    }
}
