import CoreDomain
import CoreUI

extension PersonLoans {
    /// Where the Amount goes, a line for each debt, oldest first. None when it cannot be saved.
    func destinationLines(of amount: Amount, today: Day) -> [String] {
        let parts = parts(of: amount)
        let names = parts.map { $0.loan.name(among: loans.map(\.loan)).textInSentence(today: today) }
        guard parts.count > 1 else { return names.map { "Va a \($0)" } }
        return zip(parts, names).map { part, name in "\(MoneyText(part.amount).text) a \(name)" }
    }
}
