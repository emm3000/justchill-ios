/// The field where a percentage is typed. A change that does not fit is refused whole.
public struct TypedInterest: Hashable, Sendable {
    private enum Reading {
        case fits(Interest)
        case aboveHighest
        case unreadable
    }

    private static let mostDecimals = 2
    private static let decimalSeparators: Set<Character> = [".", ","]
    private static let digits: ClosedRange<Character> = "0"..."9"

    public private(set) var text: String
    public private(set) var interest: Interest
    /// Stays until the next change that fits.
    public private(set) var isAboveHighest = false

    public init(_ interest: Interest) {
        self.interest = interest
        text = interest == .none ? "" : interest.percentage
    }

    public mutating func change(to changed: String) {
        let number = String(
            changed.trimmingPrefix { Self.isAround($0) }.reversed().trimmingPrefix { Self.isAround($0) }.reversed())
        // A `%` or a space comes in only with another number, as when "10%" is pasted.
        guard number == changed || (number != text && !number.isEmpty) else { return }
        switch Self.read(number) {
        case .fits(let read):
            text = number
            interest = read
            isAboveHighest = false
        case .aboveHighest: isAboveHighest = true
        case .unreadable: return
        }
    }

    private static func isAround(_ character: Character) -> Bool {
        character == "%" || character.isWhitespace
    }

    private static func read(_ number: String) -> Reading {
        let parts = number.split(maxSplits: 1, omittingEmptySubsequences: false) { decimalSeparators.contains($0) }
        let whole = parts[0]
        let decimals = parts.count > 1 ? parts[1] : ""
        guard (whole + decimals).allSatisfy({ digits.contains($0) }), decimals.count <= mostDecimals else {
            return .unreadable
        }
        let hundredths = decimals + String(repeating: "0", count: mostDecimals - decimals.count)
        // Too many digits for an `Int` is also above 100%.
        guard let basisPoints = Int(whole + hundredths), let interest = Interest(basisPoints: basisPoints) else {
            return .aboveHighest
        }
        return .fits(interest)
    }
}
