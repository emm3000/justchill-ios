import CoreDomain
import CoreUI

extension ListedMovement {
    func dayAndAccount(today: Day) -> String {
        [DayText(Day(movement.occurredAt), today: today).shortText, account.name]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    func spokenRow(today: Day) -> String {
        "\(title), \(dayAndAccount(today: today)), \(MoneyText(movement.amount).text)"
    }
}
