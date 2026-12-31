import CoreDomain

extension MonthlyComparison {
    public func text(for month: Month, isCurrent: Bool) -> String {
        text(than: isCurrent ? "hace un mes" : "en \(MonthText(month.previous).inSentence)")
    }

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
