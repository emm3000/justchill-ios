import CoreDomain
import CoreUI

extension PersonLoans {
    /// "Desde el 22 de noviembre" while it is open, or "Terminó de pagarte el 20 de diciembre".
    /// Nil when it is paid with no Payment, which only a copy can bring.
    func dateLine(today: Day) -> String? {
        if let openSince { return "Desde \(DayText(openSince, today: today).inSentence)" }
        return finishedAt.map { "\(direction.finishedPaying) \(DayText(Day($0), today: today).inSentence)" }
    }
}
