import CoreDomain
import CoreUI

/// The words of a Person's row in Deudas.
extension PersonLoans {
    var rowMoney: MoneyText? {
        balance.open.map { MoneyText($0) }
    }

    /// What VoiceOver says.
    func spokenRow(today: Day) -> String {
        let left = rowMoney.map { "\(direction.personOwes.lowercased()) \($0.text)" }
        return [person.name, dateLine(today: today), left].compactMap(\.self).joined(separator: ", ")
    }
}
