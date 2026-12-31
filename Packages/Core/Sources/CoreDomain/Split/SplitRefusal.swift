/// Why a Spend cannot be split, in the order that they are looked for. `docs/product/split.md`, "What is refused".
/// A Spend dated after today is `DomainError.occurredAfterToday`, and goes last.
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
