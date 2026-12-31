import CoreDomain

extension MonthlyComparison {
    /// "S/ 142.50 menos que hace un mes", or "… que en octubre" when `month` is not the current one.
    public func text(for month: Month, isCurrent: Bool) -> String {
        text(than: isCurrent ? "hace un mes" : "en \(MonthText(month.previous).inSentence)")
    }

    /// "S/ 210.00 menos que tu límite de S/ 1,800"
    public func text(forLimit limit: Amount) -> String {
        text(than: "tu límite de \(SolesText(limit: limit).text)")
    }

    private func text(than other: String) -> String {
        switch self {
        case .more(let amount): "\(MoneyText(amount).text) más que \(other)"
        case .less(let amount): "\(MoneyText(amount).text) menos que \(other)"
        case .same: "Lo mismo que \(other)"
        }
    }
}
