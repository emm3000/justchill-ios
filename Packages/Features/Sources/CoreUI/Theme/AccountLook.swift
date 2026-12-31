import CoreDomain

/// The system symbol of an Account, which has no colour. `docs/product/accounts.md`, "The types".
public enum AccountLook {
    /// An Account that was deleted and still has Movements.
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
