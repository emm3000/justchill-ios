import Foundation

public struct FilterWord: Hashable, Sendable {
    public let text: String
    let amount: Amount?
    private let spellings: [String]

    public init?(_ typed: String) {
        text = typed.withoutOuterSpaces
        guard !text.isEmpty else { return nil }
        let plainNumber = Self.plainNumber(in: text)
        amount = Self.amount(of: plainNumber)
        spellings = amount == nil ? [text] : [text, plainNumber]
    }

    func isContained(in other: String) -> Bool {
        spellings.contains { other.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }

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

    private static func amount(of number: String) -> Amount? {
        guard let match = number.wholeMatch(of: /([0-9]+)(?:\.([0-9]{1,2}))?/) else { return nil }
        let decimals = String(match.2 ?? "").padding(toLength: 2, withPad: "0", startingAt: 0)
        guard let cents = Int64(match.1 + decimals), cents <= Amount.largestStored.cents else { return nil }
        return Amount(validCents: cents)
    }
}
