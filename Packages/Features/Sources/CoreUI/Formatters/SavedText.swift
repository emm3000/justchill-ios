import CoreDomain

public struct SavedText: Equatable, Sendable {
    public let text: String

    public init(_ movement: Movement, in category: Category?) {
        let place = category.map { "en \($0.name)" } ?? "sin categoría"
        text = "Guardaste \(MoneyText(movement.amount).text) \(place)"
    }
}
