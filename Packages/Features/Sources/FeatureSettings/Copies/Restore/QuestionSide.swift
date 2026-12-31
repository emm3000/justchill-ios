import CoreDomain

/// One of the two sides of the question: a ledger, when it is from, and what it holds.
struct QuestionSide: Equatable {
    let name: String
    let moment: String
    let figures: [CountText]

    /// VoiceOver reads the side as one stop.
    var spokenText: String {
        ([name, moment] + figures.map(\.text)).joined(separator: ", ")
    }

    /// The copy and this phone. With no Loan on either, that figure is not shown.
    static func both(of question: RestoreQuestion, madeAt moment: String) -> [QuestionSide] {
        let copy = question.copy.snapshot.ledger.counts
        let phone = question.phone.counts
        let hasLoans = copy.loans > 0 || phone.loans > 0
        return [("La copia", moment, copy), ("Este teléfono", "Ahora", phone)].map { name, moment, counts in
            QuestionSide(
                name: name, moment: moment,
                figures: [.movements(counts.movements)] + (hasLoans ? [.loans(counts.loans)] : []))
        }
    }
}
