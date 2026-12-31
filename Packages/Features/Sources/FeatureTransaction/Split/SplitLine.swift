import CoreDomain

enum SplitLine: Hashable {
    case spendChanged
    case notASpend
    case sharesAboveSpend(by: Amount)
    case zeroShare
    case zeroOwnShare
    case dateAfterToday
    case nameNotAdded(String)
    case ready(Split, liveAccountName: String?)

    init?(saying refusal: SplitRefusal) {
        switch refusal {
        case .notASpend: self = .notASpend
        case .sharesAboveSpend(let excess): self = .sharesAboveSpend(by: excess)
        case .zeroShare: self = .zeroShare
        case .zeroOwnShare: self = .zeroOwnShare
        case .nobodyElse, .blankName, .personIsUser, .repeatedPerson: return nil
        }
    }
}
