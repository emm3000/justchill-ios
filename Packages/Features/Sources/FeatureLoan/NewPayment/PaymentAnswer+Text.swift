import CoreDomain
import CoreUI

/// The line under the Amount.
extension PaymentAnswer {
    func text(_ direction: LoanDirection) -> String {
        switch self {
        case .nothingLeft: direction.nothingLeft
        case .noAmount: direction.howMuchWasPaid
        case .aboveBalance(let left): "Es más de lo que \(direction.personOwes.lowercased()): \(MoneyText(left).text)"
        case .settles: direction.settles
        case .leaves(let left): "\(direction.wouldBeLeft) \(MoneyText(left).text)"
        }
    }

    var tone: PadLine.Tone {
        switch self {
        case .noAmount: .quiet
        case .nothingLeft, .settles, .leaves: .normal
        case .aboveBalance: .failure
        }
    }

    /// These two say why the Payment cannot be saved.
    var isReadAloud: Bool {
        switch self {
        case .nothingLeft, .aboveBalance: true
        case .noAmount, .settles, .leaves: false
        }
    }
}
