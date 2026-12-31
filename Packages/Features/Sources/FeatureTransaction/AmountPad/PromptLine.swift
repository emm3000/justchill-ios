import CoreDomain
import CoreUI
import SwiftUI

/// The one line of the pad that asks, or answers a tap that could not save.
struct PromptLine: View {
    let prompt: AmountPadModel.Prompt
    let type: MovementType

    var body: some View {
        PadLine(text, tone: tone)
    }

    var text: String {
        switch prompt {
        case .askAmount, .missingAmount: "¿Cuánto fue?"
        case .askCategory: "\(type.categoryQuestion) Toca y queda guardado"
        case .askCategoryAgain: "Ya no está guardado. \(type.categoryQuestionAgain)"
        case .saveFailed: "No se guardó. Toca la categoría otra vez"
        case .missingAccount: "Crea una cuenta primero"
        case .alreadyNoted: "Ya lo habías anotado"
        }
    }

    /// An answer to a tap is read aloud. A question is not, but for the one of the pad that "Deshacer" brought back,
    /// which the pad reads once when it opens.
    var isAnswer: Bool {
        switch prompt {
        case .askAmount, .askCategory, .askCategoryAgain: false
        case .missingAmount, .missingAccount, .saveFailed, .alreadyNoted: true
        }
    }

    private var tone: PadLine.Tone {
        switch prompt {
        case .askAmount: .quiet
        case .missingAmount, .missingAccount, .alreadyNoted: .attention
        case .askCategory, .askCategoryAgain: .normal
        case .saveFailed: .failure
        }
    }
}

#if DEBUG
#Preview {
    VStack(spacing: 16) {
        PromptLine(prompt: .askAmount, type: .spend)
        PromptLine(prompt: .missingAmount, type: .spend)
        PromptLine(prompt: .askCategory, type: .spend)
        PromptLine(prompt: .askCategory, type: .income)
        PromptLine(prompt: .askCategoryAgain, type: .spend)
        PromptLine(prompt: .saveFailed, type: .spend)
        PromptLine(prompt: .missingAccount, type: .spend)
        PromptLine(prompt: .alreadyNoted, type: .spend)
    }
    .padding()
}
#endif
