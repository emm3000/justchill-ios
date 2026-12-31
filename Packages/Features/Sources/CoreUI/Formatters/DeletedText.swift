import CoreDomain
import Foundation

public struct DeletedText: Equatable, Sendable {
    public let text: String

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
