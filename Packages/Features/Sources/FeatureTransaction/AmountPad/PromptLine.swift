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
        switch (prompt, type) {
        case (.askAmount, _), (.missingAmount, _): "¿Cuánto fue?"
        case (.askCategory, .spend): "¿En qué? Toca y queda guardado"
        case (.askCategory, .income): "¿De dónde vino? Toca y queda guardado"
        case (.saveFailed, _): "No se guardó. Toca la categoría otra vez"
        }
    }

    /// An answer to a tap is read aloud. A question is not.
    var isAnswer: Bool {
        switch prompt {
        case .askAmount, .askCategory: false
        case .missingAmount, .saveFailed: true
        }
    }

    private var color: Color {
        switch prompt {
        case .askAmount: .secondary
        case .missingAmount: AppColor.attention
        case .askCategory: .primary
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
        PromptLine(prompt: .saveFailed, type: .spend)
    }
    .padding()
}
#endif
