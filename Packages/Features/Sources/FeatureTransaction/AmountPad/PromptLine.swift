import CoreDomain
import CoreUI
import SwiftUI

/// The one line of the pad that asks, or answers a tap that could not save.
struct PromptLine: View {
    let prompt: AmountPadModel.Prompt
    let type: MovementType

    var body: some View {
        HStack(spacing: 8) {
            // Without it only the colour would tell the answer from the question.
            if isAnswer {
                Image(systemName: "exclamationmark.circle.fill")
                    .accessibilityHidden(true)
            }
            Text(verbatim: text)
        }
        .font(.headline)
        .foregroundStyle(color)
        .multilineTextAlignment(.center)
    }

    var text: String {
        switch prompt {
        case .askAmount, .missingAmount: "¿Cuánto fue?"
        case .askCategory: "\(type.categoryQuestion) Toca y queda guardado"
        case .askCategoryAgain: "Ya no está guardado. \(type.categoryQuestionAgain)"
        case .saveFailed: "No se guardó. Toca la categoría otra vez"
        case .alreadyNoted: "Ya lo habías anotado"
        }
    }

    /// An answer to a tap, and what "Deshacer" did, are read aloud. A question is not.
    var isReadAloud: Bool {
        isAnswer || prompt == .askCategoryAgain
    }

    private var isAnswer: Bool {
        switch prompt {
        case .askAmount, .askCategory, .askCategoryAgain: false
        case .missingAmount, .saveFailed, .alreadyNoted: true
        }
    }

    private var color: Color {
        switch prompt {
        case .askAmount: .secondary
        case .missingAmount, .alreadyNoted: AppColor.attention
        case .askCategory, .askCategoryAgain: .primary
        case .saveFailed: .red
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
        PromptLine(prompt: .alreadyNoted, type: .spend)
    }
    .padding()
}
#endif
