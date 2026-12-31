import CoreDomain
import CoreUI
import Foundation

/// The words of a Movement's row.
extension ListedMovement {
    private static let noCategory = "Sin categoría"

    var title: String {
        note.isEmpty ? categoryName : note
    }

    /// The Category, unless the title already says it, and the Account. Nil with nothing to say.
    var secondLine: String? {
        secondLineParts.isEmpty ? nil : secondLineParts.joined(separator: " · ")
    }

    var money: MoneyText {
        switch movement.type {
        case .income: MoneyText(movement.amount, sign: .positive)
        case .spend: MoneyText(movement.amount)
        }
    }

    /// What VoiceOver says. The type is a word, so the Amount needs no sign.
    var spokenText: String {
        let type =
            switch movement.type {
            case .income: "Ingreso"
            case .spend: "Gasto"
            }
        let amount = "\(type) \(MoneyText(movement.amount).text)"
        return ([title] + secondLineParts + [amount]).joined(separator: ", ")
    }

    private var note: String {
        movement.description.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var categoryName: String {
        category?.name ?? Self.noCategory
    }

    private var secondLineParts: [String] {
        let isCategoryInTitle = categoryName.lowercased() == title.lowercased()
        return [isCategoryInTitle ? "" : categoryName, account.name].filter { !$0.isEmpty }
    }
}
