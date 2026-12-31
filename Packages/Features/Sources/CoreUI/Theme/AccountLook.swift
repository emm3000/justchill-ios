import CoreDomain

public enum AccountLook {
    public static let deletedSymbolName = "wallet.bifold.fill"

    public static func symbolName(of type: AccountType) -> String {
        switch type {
        case .cash: "banknote.fill"
        case .bank: "building.columns.fill"
        case .creditCard: "creditcard.fill"
        case .wallet: "smartphone"
        case .investment: "chart.line.uptrend.xyaxis"
        }
    }
}
