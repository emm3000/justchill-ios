import CoreDomain
import CoreUI

extension ListedMovement {
    var secondLine: String? {
        let parts = secondLineParts()
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    var money: MoneyText {
        movement.money
    }

    var spokenText: String {
        let amount = "\(movement.type.name) \(MoneyText(movement.amount).text)"
        return ([title] + secondLineParts() + [amount]).joined(separator: ", ")
    }

    func secondLineParts(showsCategory: Bool = true) -> [String] {
        let isCategoryInTitle = categoryName.lowercased() == title.lowercased()
        return [showsCategory && !isCategoryInTitle ? categoryName : "", account.name].filter { !$0.isEmpty }
    }
}
