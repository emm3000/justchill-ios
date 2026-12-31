import CoreDomain
import CoreUI

/// The words around the last Months.
extension LastMonths {
    /// There are two at least, and six at most.
    private static let numbersInWords = [2: "dos", 3: "tres", 4: "cuatro", 5: "cinco", 6: "seis"]

    /// "Tus últimos seis meses", or "Los seis meses hasta noviembre" when the Month shown is not the current one.
    func title(isCurrent: Bool) -> String {
        let number = Self.numbersInWords[months.count] ?? "\(months.count)"
        return isCurrent ? "Tus últimos \(number) meses" : "Los \(number) meses hasta \(shownMonthName)"
    }

    /// What stands beside the title about the limits.
    var captionText: String? {
        switch limitCaption {
        case nil: nil
        case .pointsOnly: "Límite en puntos"
        case .everyMonth(let limit): "Límite \(SolesText(limit: limit).text)"
        case .shownMonth(let limit): "Límite de \(shownMonthName) \(SolesText(limit: limit).text)"
        }
    }

    /// The last one is the Month shown.
    private var shownMonthName: String {
        months.last.map { MonthText($0.month).inSentence } ?? ""
    }
}

extension PastMonth {
    /// "Dic", never with the year.
    var shortName: String {
        MonthText(month).shortName
    }

    /// "1,158"
    var solesUnderBar: String {
        SolesText(wholeSoles).number
    }

    /// What VoiceOver says.
    var spokenText: String {
        let spent = "\(MonthText(month).name): gastaste \(MoneyText(spend).text)"
        guard let limit else { return spent }
        return "\(spent), límite \(SolesText(limit: limit).text)"
    }
}
