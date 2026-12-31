import CoreDomain
import CoreUI

extension PersonLoans {
    var rowMoney: MoneyText? {
        balance.open.map { MoneyText($0) }
    }

    func spokenRow(today: Day) -> String {
        let left = rowMoney.map { "\(direction.personOwes.lowercased()) \($0.text)" }
        return [person.name, dateLine(today: today), left].compactMap(\.self).joined(separator: ", ")
    }
}
