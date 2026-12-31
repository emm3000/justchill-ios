import Foundation

public struct TypedRangeEnd: Hashable, Sendable {
    public static let empty = TypedRangeEnd(validText: "")

    public let text: String

    public init?(_ typed: String) {
        let text = typed.withoutSolesSymbol
        guard text.wholeMatch(of: /[0-9]{0,7}(?:[.,][0-9]{0,2})?/) != nil else { return nil }
        self.init(validText: text)
    }

    public init(_ amount: Amount?) {
        guard let amount else {
            self = .empty
            return
        }
        let (soles, cents) = amount.cents.quotientAndRemainder(dividingBy: Amount.centsPerSol)
        self.init(validText: cents == 0 ? "\(soles)" : "\(soles).\(cents < 10 ? "0" : "")\(cents)")
    }

    private init(validText: String) {
        text = validText
    }

    public var amount: Amount? {
        guard !text.isEmpty else { return nil }
        let parts = text.split(omittingEmptySubsequences: false) { $0 == "." || $0 == "," }
        let decimals = parts.count == 2 ? String(parts[1]) : ""
        let cents = Int64(parts[0] + decimals.padding(toLength: 2, withPad: "0", startingAt: 0)) ?? 0
        return Amount(validCents: cents)
    }
}
