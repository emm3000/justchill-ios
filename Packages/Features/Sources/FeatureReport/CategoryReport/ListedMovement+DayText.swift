import CoreDomain
import CoreUI

/// The words of a row on the page of a Category. Its title is the one of every list.
extension ListedMovement {
    /// "Hoy · Yape"
    func dayAndAccount(today: Day) -> String {
        [DayText(Day(movement.occurredAt), today: today).shortText, account.name]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    /// What VoiceOver says.
    func spokenRow(today: Day) -> String {
        "\(title), \(dayAndAccount(today: today)), \(MoneyText(movement.amount).text)"
    }
}
