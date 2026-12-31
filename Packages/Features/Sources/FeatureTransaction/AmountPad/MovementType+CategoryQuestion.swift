import CoreDomain

extension MovementType {
    var categoryQuestion: String {
        switch self {
        case .spend: "¿En qué?"
        case .income: "¿De dónde vino?"
        }
    }

    var categoryQuestionAgain: String {
        switch self {
        case .spend: "¿En qué fue?"
        case .income: "¿De dónde vino?"
        }
    }
}
