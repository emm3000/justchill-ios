import CoreDomain

extension EditLoanModel.Answer {
    var text: String {
        switch self {
        case .belowPaid(let stored):
            "\(stored.loan.direction.alreadyPaid(stored.paid, by: stored.loan.person)). La deuda no puede ser menor"
        case .failed(let failure):
            failure.text(editing: "la deuda")
        }
    }
}
