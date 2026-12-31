import CoreDomain
import CoreUI

struct OtherDirectionText: Equatable {
    let title: String
    let line: String?
    let money: MoneyText?

    init(_ other: PersonLoans, isShownOpen: Bool, today: Day) {
        line = other.dateLine(today: today)
        money = other.balance.open.map { MoneyText($0) }
        if money == nil {
            title = other.direction.personOwed
        } else {
            title = isShownOpen ? other.direction.personAlsoOwes : other.direction.personOwes
        }
    }

    var spokenText: String {
        [title, line, money?.text].compactMap(\.self).joined(separator: ", ")
    }
}
