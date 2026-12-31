/// The Amounts that a Filter lets pass, both ends included. `docs/product/search.md`, "The Amounts".
public enum AmountRange: Hashable, Sendable {
    case from(Amount)
    case upTo(Amount)
    case between(ClosedRange<Amount>)

    /// Nil when it lets every Amount pass. Two ends the wrong way round are put in order, and then a lower end at zero
    /// is the same as none.
    public init?(from first: Amount?, to second: Amount?) {
        var lower = first
        var upper = second
        if let first, let second {
            lower = min(first, second)
            upper = max(first, second)
        }
        if lower == .zero { lower = nil }
        switch (lower, upper) {
        case (nil, nil): return nil
        case (let lower?, nil): self = .from(lower)
        case (nil, let upper?): self = .upTo(upper)
        case (let lower?, let upper?): self = .between(lower...upper)
        }
    }

    public var lower: Amount? {
        switch self {
        case .from(let lower): lower
        case .upTo: nil
        case .between(let range): range.lowerBound
        }
    }

    public var upper: Amount? {
        switch self {
        case .from: nil
        case .upTo(let upper): upper
        case .between(let range): range.upperBound
        }
    }

    func contains(_ amount: Amount) -> Bool {
        switch self {
        case .from(let lower): amount >= lower
        case .upTo(let upper): amount <= upper
        case .between(let range): range.contains(amount)
        }
    }
}
