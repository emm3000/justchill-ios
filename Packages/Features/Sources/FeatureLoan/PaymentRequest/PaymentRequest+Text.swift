import CoreDomain
import CoreUI

extension PaymentRequest {
    /// The message: how much, where it comes from, and thanks.
    func text(today: Day) -> String {
        let question = "Hola, \(person.name). ¿Me puedes pagar los \(MoneyText(amount).text) cuando tengas?"
        return [question, origin(today: today), "¡Gracias!"].compactMap(\.self).joined(separator: " ")
    }

    private func origin(today: Day) -> String? {
        guard !namedLoans.isEmpty else { return paid.map { "Ya me diste \(MoneyText($0).text)." } }
        let names = namedLoans.map { $0.name(among: namedLoans).textAsOrigin(today: today) }
        if names.count == 1, paid == nil { return "Son \(names[0])." }
        let parts = zip(namedLoans, names).map { loan, name in "\(MoneyText(loan.totalDue).text) \(name)" }
        let alreadyPaid = paid.map { ", menos los \(MoneyText($0).text) que ya me diste" } ?? ""
        return "Son \(Self.inOneLine(parts))\(alreadyPaid)."
    }

    private static func inOneLine(_ parts: [String]) -> String {
        guard parts.count > 1 else { return parts.joined() }
        return "\(parts.dropLast().joined(separator: ", ")) y \(parts[parts.count - 1])"
    }
}

extension LoanName {
    /// "de «Almuerzo»", or "del 3 de diciembre" with no note. It is read on another day, so never "de hoy".
    fileprivate func textAsOrigin(today: Day) -> String {
        switch self {
        case .note, .noteAndDay: "de «\(text(today: today))»"
        case .day(let day): "del \(DayText(day, today: today).date)"
        }
    }
}
