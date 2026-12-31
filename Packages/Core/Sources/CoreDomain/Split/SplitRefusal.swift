public enum SplitRefusal: Hashable, Sendable {
    case notASpend
    case nobodyElse
    case blankName
    case personIsUser
    case repeatedPerson
    case sharesAboveSpend(by: Amount)
    case zeroShare
    case zeroOwnShare
}
