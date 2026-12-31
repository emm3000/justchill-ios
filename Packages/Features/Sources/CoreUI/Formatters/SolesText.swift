import CoreDomain

/// Whole soles, with no cents.
public struct SolesText: Equatable, Sendable {
    /// "1,800"
    public let number: String

    public init(_ soles: Int64) {
        number = MoneyText.grouped(String(soles))
    }

    /// How a limit is written. The cents that only a copy can bring are cut off.
    public init(limit: Amount) {
        self.init(limit.cents / Amount.centsPerSol)
    }

    /// "S/ 1,800"
    public var text: String {
        MoneyText.symbol + number
    }
}
