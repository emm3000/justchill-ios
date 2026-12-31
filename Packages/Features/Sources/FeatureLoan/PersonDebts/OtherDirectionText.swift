import CoreDomain
import CoreUI

/// The words of the row that leads to the other direction of a Person.
struct OtherDirectionText: Equatable {
    let title: String
    let line: String?
    /// Nil when it is paid.
    let money: MoneyText?

    /// `isShownOpen` says whether the direction on screen has something left.
    init(_ other: PersonLoans, isShownOpen: Bool, today: Day) {
        line = other.dateLine(today: today)
        money = other.balance.open.map { MoneyText($0) }
        if money == nil {
            title = other.direction.personOwed
        } else {
            title = isShownOpen ? other.direction.personAlsoOwes : other.direction.personOwes
        }
    }

    /// What VoiceOver says.
    var spokenText: String {
        [title, line, money?.text].compactMap(\.self).joined(separator: ", ")
    }
}
