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

    /// The same inside a sentence: "la deuda del 2 dic" with no note.
    func textInSentence(today: Day) -> String {
        switch self {
        case .note, .noteAndDay: text(today: today)
        case .day(let day): "la deuda del \(ShortDayText(day, today: today).date)"
        }
    }
}
