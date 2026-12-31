import CoreDomain

/// An Amount in the few characters that fit under a day: "<1", "271", "1.2k" or "12M".
public struct ShortAmountText: Equatable, Sendable {
    private static let centsPerSol: Int64 = 100
    private static let centsPerThousand: Int64 = 100_000
    private static let centsPerMillion: Int64 = 100_000_000
    /// The first number that is written in the next unit.
    private static let nextUnit: Int64 = 1_000

    public let text: String

    public init(_ amount: Amount) {
        let soles = Self.rounded(amount, to: Self.centsPerSol)
        let thousands = Self.rounded(amount, to: Self.centsPerThousand)
        if amount.cents < Self.centsPerSol {
            text = "<1"
        } else if soles < Self.nextUnit {
            text = "\(soles)"
        } else if thousands < Self.nextUnit {
            text = "\(Self.shortNumber(amount, in: Self.centsPerThousand))k"
        } else {
            text = "\(Self.shortNumber(amount, in: Self.centsPerMillion))M"
        }
    }

    /// One decimal under ten, unless it is zero, and none from ten on.
    private static func shortNumber(_ amount: Amount, in centsPerUnit: Int64) -> String {
        let (whole, tenth) = rounded(amount, to: centsPerUnit / 10).quotientAndRemainder(dividingBy: 10)
        guard whole < 10 else { return "\(rounded(amount, to: centsPerUnit))" }
        return tenth == 0 ? "\(whole)" : "\(whole).\(tenth)"
    }

    /// How many units it is, to the nearest and with halves up.
    private static func rounded(_ amount: Amount, to centsPerUnit: Int64) -> Int64 {
        (amount.cents + centsPerUnit / 2) / centsPerUnit
    }
}
