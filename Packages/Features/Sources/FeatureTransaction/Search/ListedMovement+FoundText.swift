import CoreDomain
import CoreUI

extension ListedMovement {
    func foundLine(by filter: MovementFilter, today: Day) -> String {
        foundLineParts(by: filter, today: today).joined(separator: " · ")
    }

    func spokenFoundText(by filter: MovementFilter, today: Day) -> String {
        let amount = "\(movement.type.name) \(MoneyText(movement.amount).text)"
        return ([title] + foundLineParts(by: filter, today: today) + [amount]).joined(separator: ", ")
    }

    private func foundLineParts(by filter: MovementFilter, today: Day) -> [String] {
        let day = DayText(Day(movement.occurredAt), today: today).text
        return [day] + secondLineParts(showsCategory: filter.categoryIDs.count != 1)
    }
}
