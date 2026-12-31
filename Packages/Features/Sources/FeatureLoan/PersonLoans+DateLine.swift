import CoreDomain
import CoreUI

extension PersonLoans {
    func dateLine(today: Day) -> String? {
        if let openSince { return "Desde \(DayText(openSince, today: today).inSentence)" }
        return finishedAt.map { "\(direction.finishedPaying) \(DayText(Day($0), today: today).inSentence)" }
    }
}
