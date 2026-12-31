import CoreDomain

struct MonthLineText {
    let line: MonthLine
    let answer: MonthAnswer
    let today: Day

    var referenceName: String? {
        switch line.reference {
        case .limit(let limit): "Límite \(SolesText(limit: limit).text)"
        case .monthBefore: MonthText(line.month.previous).name
        case nil: nil
        }
    }

    var dotName: String? {
        line.isFirstDay ? "Tu línea empieza aquí" : nil
    }

    var ends: (first: String, last: String) {
        let month = ShortDayText.monthName(of: line.month)
        return ("1 \(month)", "\(line.month.length) \(month)")
    }

    var spokenText: String {
        let month = MonthText(line.month).inSentence
        if case .limit(let limit) = line.reference, let leftToSpend = answer.leftToSpend {
            let rest =
                switch leftToSpend {
                case .left(let left): "te quedan \(MoneyText(left).text)"
                case .over(let over): "te pasaste \(MoneyText(over).text)"
                }
            return "Llevas \(MoneyText(answer.spend).text) gastados en \(month). "
                + "Tu límite es \(SolesText(limit: limit).text) y \(rest)"
        }
        let start =
            answer.isClosed
            ? "Gastaste \(MoneyText(answer.spend).text) en \(month)"
            : "Llevas \(MoneyText(line.spentWhereItEnds).text) gastados al \(todayInSentence)"
        return [start, clause].compactMap { $0 }.joined(separator: ", ")
    }

    private var clause: String? {
        switch answer.sentence {
        case .compared(let comparison):
            comparison.text(for: line.month, isCurrent: !answer.isClosed).withSmallFirstLetter(comparison == .same)
        case .comparedToLimit(let comparison, let limit):
            comparison.text(forLimit: limit).withSmallFirstLetter(comparison == .same)
        case .countingSince: "contando desde el \(todayInSentence)"
        case .soFar, .noSentence, .spentOfLimit, .lastDay, .eachDay: nil
        }
    }

    private var todayInSentence: String {
        "\(today.number) de \(MonthText(today.month).inSentence)"
    }
}

extension String {
    fileprivate func withSmallFirstLetter(_ isWord: Bool) -> String {
        // "Lo mismo que…" begins with a word, and "S/ 142.50 menos que…" with a symbol that has to stay.
        isWord ? prefix(1).lowercased() + dropFirst() : self
    }
}
