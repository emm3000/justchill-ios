import CoreDomain
import CoreUI

extension FoundMovements {
    struct SummaryLine: Equatable {
        let label: String
        let money: MoneyText?

        var text: String {
            guard let money else { return label }
            return "\(label) \(money.text)"
        }
    }

    var summaryLines: [SummaryLine] {
        switch total {
        case nil: []
        case .spent(let spent): [SummaryLine(label: "\(countText),", money: MoneyText(spent))]
        case .cameIn(let cameIn): [SummaryLine(label: "\(countText),", money: MoneyText(cameIn, sign: .positive))]
        case .both(let spent, let cameIn):
            [
                SummaryLine(label: countText, money: nil),
                SummaryLine(label: "Gastaste", money: MoneyText(spent)),
                SummaryLine(label: "Entró", money: MoneyText(cameIn, sign: .positive)),
            ]
        }
    }

    var leftOutText: String? {
        leavesOutOlder ? "Solo cuenta los \(Self.most) movimientos más recientes." : nil
    }

    var spokenSummary: String {
        let totals: [String] =
            switch total {
            case nil: []
            case .spent(let spent): [spent.spokenAsSpent]
            case .cameIn(let cameIn): [cameIn.spokenAsIncome]
            case .both(let spent, let cameIn): [spent.spokenAsSpent, cameIn.spokenAsIncome]
            }
        let summary = ([countText] + totals).joined(separator: ", ")
        return [summary, leftOutText].compactMap(\.self).joined(separator: ". ")
    }

    private var countText: String {
        MovementCountText(count).text
    }
}

extension FoundMonth {
    func title(today: Day) -> String {
        "\(MonthText(month).title(today: today)), \(countText)"
    }

    var money: MoneyText {
        switch total {
        case .spent(let spent): MoneyText(spent)
        case .cameIn(let cameIn): MoneyText(cameIn, sign: .positive)
        }
    }

    func spokenText(today: Day) -> String {
        switch total {
        case .spent(let spent): "\(title(today: today)), \(spent.spokenAsSpent)"
        case .cameIn(let cameIn): "\(title(today: today)), \(cameIn.spokenAsIncome)"
        }
    }

    private var countText: String {
        guard leavesOutOlder else { return MovementCountText(movements.count).text }
        return movements.count == 1 ? "el más reciente" : "los \(movements.count) más recientes"
    }
}

extension Amount {
    fileprivate var spokenAsSpent: String {
        "gastaste \(MoneyText(self).text)"
    }

    fileprivate var spokenAsIncome: String {
        "entró \(MoneyText(self).text)"
    }
}
