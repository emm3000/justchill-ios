enum LastTry<Answer: Equatable>: Equatable {
    case none
    case writing
    case refused(Answer)
    case done

    var answer: Answer? {
        if case .refused(let answer) = self { answer } else { nil }
    }

    var acceptsTaps: Bool {
        switch self {
        case .none, .refused: true
        case .writing, .done: false
        }
    }
}
