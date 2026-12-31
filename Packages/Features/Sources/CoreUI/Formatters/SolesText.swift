import CoreDomain

public struct SolesText: Equatable, Sendable {
    public let number: String

    public init(_ soles: Int64) {
        number = MoneyText.grouped(String(soles))
    }

    public init(limit: Amount) {
        self.init(limit.cents / Amount.centsPerSol)
    }

    public var text: String {
        MoneyText.symbol + number
    }
}
