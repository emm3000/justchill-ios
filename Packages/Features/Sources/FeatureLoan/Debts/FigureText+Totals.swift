import CoreDomain
import CoreUI

extension FigureText {
    /// The two directions are never subtracted.
    init(totalsOf ledger: LoanLedger) {
        let lent = ledger.total(.lent).map { MoneyText($0) }
        let borrowed = ledger.total(.borrowed).map { MoneyText($0) }
        if let lent {
            self.init(
                title: LoanDirection.lent.everybodyOwes, money: lent, detail: borrowed.map { "Y tú debes \($0.text)" })
        } else if let borrowed {
            self.init(title: LoanDirection.borrowed.everybodyOwes, money: borrowed, detail: nil)
        } else {
            self.init(title: "Cuentas claras", money: nil, detail: "Nadie te debe y no debes nada.")
        }
    }
}
