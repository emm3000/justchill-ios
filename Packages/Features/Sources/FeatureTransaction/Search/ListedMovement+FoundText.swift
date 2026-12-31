import CoreDomain
import CoreUI

/// The words of a Movement's row in Buscar: the ones of Inicio, with the day.
extension ListedMovement {
    /// "Martes 22 · Transporte · Efectivo". The Category is left out when it is the only one chosen.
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
