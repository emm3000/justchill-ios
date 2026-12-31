import CoreDomain
import CoreUI

public struct SavedSplitText: Equatable, Sendable {
    public let text: String

    public init(_ split: Split) {
        text = "Repartiste \(MoneyText(split.originalSpend.amount).text). Te deben \(MoneyText(split.owed).text)"
    }
}
