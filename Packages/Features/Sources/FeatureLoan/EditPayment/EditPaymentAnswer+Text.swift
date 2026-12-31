import CoreDomain
import CoreUI

extension EditPaymentModel.Answer {
    func text(today: Day) -> String {
        switch self {
        case .aboveRoom(let room, let loan):
            """
            En \(loan.name.textInSentence(today: today)) caben \(MoneyText(room).text). \
            Lo demás, anótalo como otro pago
            """
        case .failed(let failure):
            failure.text(editing: "el pago")
        }
    }
}
