import CoreDomain
import CoreUI

extension LastMonths {
    private static let numbersInWords = [2: "dos", 3: "tres", 4: "cuatro", 5: "cinco", 6: "seis"]

    func title(isCurrent: Bool) -> String {
        let number = Self.numbersInWords[months.count] ?? "\(months.count)"
        return isCurrent ? "Tus últimos \(number) meses" : "Los \(number) meses hasta \(shownMonthName)"
    }

    var captionText: String? {
        switch limitCaption {
        case nil: nil
        case .pointsOnly: "Límite en puntos"
        case .everyMonth(let limit): "Límite \(SolesText(limit: limit).text)"
        case .shownMonth(let limit): "Límite de \(shownMonthName) \(SolesText(limit: limit).text)"
        }
    }

    private var shownMonthName: String {
        months.last.map { MonthText($0.month).inSentence } ?? ""
    }
}

extension PastMonth {
    var shortName: String {
        MonthText(month).shortName
    }

    var solesUnderBar: String {
        SolesText(wholeSoles).number
    }

    var spokenText: String {
        let spent = "\(MonthText(month).name): gastaste \(MoneyText(spend).text)"
        guard let limit else { return spent }
        return "\(spent), límite \(SolesText(limit: limit).text)"
    }
}
