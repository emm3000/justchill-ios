import CoreDomain

extension MonthlyComparison {
    /// "S/ 142.50 menos que hace un mes", or "… que en octubre" when `month` is not the current one.
    public func text(for month: Month, isCurrent: Bool) -> String {
        let before = isCurrent ? "hace un mes" : "en \(MonthText(month.previous).inSentence)"
        return switch self {
        case .more(let amount): "\(MoneyText(amount).text) más que \(before)"
        case .less(let amount): "\(MoneyText(amount).text) menos que \(before)"
        case .same: "Lo mismo que \(before)"
        }
    }
}
