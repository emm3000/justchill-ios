import CoreDomain

/// What the app says after a save: "Guardaste S/ 18.00 en Comida", or "… sin categoría".
public struct SavedText: Equatable, Sendable {
    public let text: String

    public init(_ movement: Movement, in category: Category?) {
        let place = category.map { "en \($0.name)" } ?? "sin categoría"
        text = "Guardaste \(MoneyText(movement.amount).text) \(place)"
    }
}
