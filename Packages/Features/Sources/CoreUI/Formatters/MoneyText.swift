import CoreDomain

/// An Amount as it is written, "S/ 1,234.56", and as VoiceOver says it.
public struct MoneyText: Equatable, Sendable {
    // The space does not break, so an Amount never wraps after its symbol.
    private static let symbol = "S/\u{00A0}"
    private static let digitsInGroup = 3
    private static let centsPerSol: Int64 = 100

    public let sign: MoneySign
    private let number: String

    public init(_ amount: Amount, sign: MoneySign = .unsigned) {
        let (soles, cents) = amount.cents.quotientAndRemainder(dividingBy: Self.centsPerSol)
        self.sign = sign
        number = "\(Self.grouped(String(soles))).\(cents < 10 ? "0" : "")\(cents)"
    }

    public init(_ net: Net) {
        switch net {
        case .positive(let amount): self.init(amount, sign: .positive)
        case .zero: self.init(Amount.zero)
        case .negative(let amount): self.init(amount, sign: .negative)
        }
    }

    public var text: String {
        sign.symbol + Self.symbol + number
    }

    public var spokenText: String {
        guard let word = sign.spokenWord else { return "\(number) soles" }
        return "\(word) \(number) soles"
    }

    private static func grouped(_ digits: String) -> String {
        guard digits.count > digitsInGroup else { return digits }
        return "\(grouped(String(digits.dropLast(digitsInGroup)))),\(digits.suffix(digitsInGroup))"
    }
}
