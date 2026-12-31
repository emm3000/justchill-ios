import CoreDomain
import CoreUI

/// The words of a Movement's row in Inicio. Its title is the one of every list.
extension ListedMovement {
    /// The Category, unless the title already says it, and the Account. Nil with nothing to say.
    var secondLine: String? {
        let parts = secondLineParts()
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    var money: MoneyText {
        movement.money
    }

    /// What VoiceOver says. The type is a word, so the Amount needs no sign.
    var spokenText: String {
        let amount = "\(movement.type.name) \(MoneyText(movement.amount).text)"
        return ([title] + secondLineParts() + [amount]).joined(separator: ", ")
    }

    func secondLineParts(showsCategory: Bool = true) -> [String] {
        let isCategoryInTitle = categoryName.lowercased() == title.lowercased()
        return [showsCategory && !isCategoryInTitle ? categoryName : "", account.name].filter { !$0.isEmpty }
    }
}
