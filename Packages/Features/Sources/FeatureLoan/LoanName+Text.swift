import CoreDomain
import CoreUI

extension LoanName {
    /// "Entradas al concierto", "Almuerzo del 2 dic", or "Deuda del 2 dic" with no note.
    func text(today: Day) -> String {
        switch self {
        case .note(let note): note
        case .noteAndDay(let note, let day): "\(note) del \(ShortDayText(day, today: today).date)"
        case .day(let day): "Deuda del \(ShortDayText(day, today: today).date)"
        }
    }
}
