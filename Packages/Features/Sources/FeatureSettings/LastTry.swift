/// What came of the last thing the person asked a form to write. `Answer` says why it was refused.
enum LastTry<Answer: Equatable>: Equatable {
    case none
    case writing
    case refused(Answer)
    case done

    var answer: Answer? {
        if case .refused(let answer) = self { answer } else { nil }
    }

    /// False while it writes, and after it until the form is gone.
    var acceptsTaps: Bool {
        switch self {
        case .none, .refused: true
        case .writing, .done: false
        }
    }
}
