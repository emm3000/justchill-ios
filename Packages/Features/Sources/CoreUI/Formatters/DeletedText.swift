import CoreDomain
import Foundation

/// What the app says after a delete: "Borraste Almuerzo, S/ 18.00", or "Borraste un gasto de S/ 18.00".
public struct DeletedText: Equatable, Sendable {
    public let text: String

    /// `category` is nil when the Movement is Uncategorized or its Category was deleted.
    public init(_ movement: Movement, in category: CoreDomain.Category?) {
        let amount = MoneyText(movement.amount).text
        let note = movement.description.trimmingCharacters(in: .whitespacesAndNewlines)
        if let name = note.isEmpty ? category?.name : note {
            text = "Borraste \(name), \(amount)"
        } else {
            switch movement.type {
            case .spend: text = "Borraste un gasto de \(amount)"
            case .income: text = "Borraste un ingreso de \(amount)"
            }
        }
    }
}
