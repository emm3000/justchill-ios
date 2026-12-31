import Foundation

/// What a person types to find Movements. `docs/product/search.md`, "What the word finds".
public struct FilterWord: Hashable, Sendable {
    /// As typed, with no space at the ends.
    public let text: String
    /// Nil when the word is only text.
    let amount: Amount?
    /// As typed and, when it is an Amount, also as its reading leaves it: "3,200" and "3200".
    private let spellings: [String]

    /// Nil with nothing typed.
    public init?(_ typed: String) {
        text = typed.withoutOuterSpaces
        guard !text.isEmpty else { return nil }
        let plainNumber = Self.plainNumber(in: text)
        amount = Self.amount(of: plainNumber)
        spellings = amount == nil ? [text] : [text, plainNumber]
    }

    /// Whether a note or a name contains it. Capitals and accents make no difference, and `n` is `ñ`.
    func isContained(in other: String) -> Bool {
        spellings.contains { other.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }

    /// With no `S/` and no comma for thousands. Without a point, a last comma before one or two digits is the point.
    private static func plainNumber(in text: String) -> String {
        var number = text.withoutSolesSymbol
        if !number.contains("."), let comma = number.lastIndex(of: ",") {
            let decimals = number[comma...].dropFirst()
            if (1...2).contains(decimals.count), decimals.allSatisfy(\.isPlainDigit) {
                number.replaceSubrange(comma...comma, with: ".")
            }
        }
        return number.replacing(",", with: "")
    }

    /// Nil for what is not digits, alone or with a point and one or two decimals, and for what no Amount reaches.
    private static func amount(of number: String) -> Amount? {
        guard let match = number.wholeMatch(of: /([0-9]+)(?:\.([0-9]{1,2}))?/) else { return nil }
        let decimals = String(match.2 ?? "").padding(toLength: 2, withPad: "0", startingAt: 0)
        guard let cents = Int64(match.1 + decimals), cents <= Amount.largestStored.cents else { return nil }
        return Amount(validCents: cents)
    }
}
