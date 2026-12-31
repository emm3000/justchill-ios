/// The limit of a Month minus all its Spends. An Amount is never negative, so the sign is the case.
public enum LeftToSpend: Equatable, Sendable {
    case left(Amount)
    /// By how much the Month is over its limit.
    case over(Amount)

    init(limit: Amount, spend: Amount) {
        if spend > limit {
            self = .over(Amount(validCents: spend.cents - limit.cents))
        } else {
            self = .left(Amount(validCents: limit.cents - spend.cents))
        }
    }
}
