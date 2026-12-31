import Foundation

public struct TypedAmount: Hashable, Sendable {
    private static let mostWholeDigits = 7
    private static let mostDecimals = 2
    private static let decimalPoint: Character = "."

    private var text = ""

    public init() {}

    public init(_ amount: Amount) {
        let (soles, cents) = amount.cents.quotientAndRemainder(dividingBy: Amount.centsPerSol)
        text = String(soles)
        guard cents > 0 else { return }
        text += "\(Self.decimalPoint)\(cents < 10 ? "0" : "")\(cents)"
    }

    public var shown: String {
        var grouped = wholeDigits
        for offset in stride(from: grouped.count - 3, to: 0, by: -3) {
            grouped.insert(",", at: grouped.index(grouped.startIndex, offsetBy: offset))
        }
        guard let decimals else { return grouped }
        return grouped + String(Self.decimalPoint) + decimals
    }

    public var amount: Amount {
        let soles = Int64(wholeDigits) ?? 0
        let cents = Int64((decimals ?? "").padding(toLength: Self.mostDecimals, withPad: "0", startingAt: 0)) ?? 0
        return Amount(validCents: soles * Amount.centsPerSol + cents)
    }

    private var wholeDigits: String {
        String(text.prefix { $0 != Self.decimalPoint })
    }

    private var decimals: String? {
        text.firstIndex(of: Self.decimalPoint).map { String(text[$0...].dropFirst()) }
    }

    public mutating func enter(_ digit: Digit) {
        let before = self
        if let decimals {
            guard decimals.count < Self.mostDecimals else { return }
        } else if text == "0" {
            text = ""
        } else if wholeDigits.count >= Self.mostWholeDigits {
            return
        }
        text += String(digit.rawValue)
        if amount > .largestStored { self = before }
    }

    public mutating func enterDecimalPoint() {
        guard decimals == nil else { return }
        if text.isEmpty { text = "0" }
        text.append(Self.decimalPoint)
    }

    public mutating func deleteLast() {
        text = String(text.dropLast())
    }

    public mutating func clear() {
        text = ""
    }
}
