import CoreDomain
import CoreUI

extension RestoredCopy {
    public var text: String {
        let year = madeOn.month.year == today.month.year ? "" : " de \(madeOn.month.year)"
        let start = "Volvió tu copia del \(madeOn.number) de \(MonthText(madeOn.month).inSentence)\(year)"
        let counts = [
            (landed.movements, CountText.movements(landed.movements)), (landed.loans, CountText.loans(landed.loans)),
        ]
        guard let figures = NamesText(counts.filter { $0.0 > 0 }.map(\.1.text)) else { return start }
        return "\(start), con \(figures.text)"
    }
}
