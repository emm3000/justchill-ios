import CoreUI
import SwiftUI

/// Under the page: what the last try answered, and what to do with the changes.
struct SaveChangesBar: View {
    let answer: EditMovementModel.Answer?
    let hasChanges: Bool
    let canSave: Bool
    let onSave: () -> Void
    let onForget: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if let answer { AnswerLine(answer: answer) }
            if hasChanges {
                AccentButton("Guardar cambios", action: onSave)
                    .disabled(!canSave)
                Button(action: onForget) {
                    Text(verbatim: "Dejar como estaba")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .neutralTint()
            }
        }
        .padding()
        .background(.bar)
    }
}

/// Why nothing was written, or what is missing to write it.
struct AnswerLine: View {
    let answer: EditMovementModel.Answer

    var body: some View {
        HStack(spacing: 8) {
            // Without it only the colour would say that something is wrong.
            Image(systemName: "exclamationmark.circle.fill")
                .accessibilityHidden(true)
            Text(verbatim: text)
        }
        .font(.headline)
        .foregroundStyle(color)
        .multilineTextAlignment(.center)
    }

    var text: String {
        switch answer {
        case .dayNotReached: "Ese día aún no llega. Elige otro"
        case .saveFailed: "No se guardó. Prueba otra vez"
        case .deleteFailed: "No se borró. Prueba otra vez"
        case .missingAccount: "Elige una cuenta primero"
        case .noAccounts: "Crea una cuenta primero"
        }
    }

    private var color: Color {
        switch answer {
        case .dayNotReached, .saveFailed, .deleteFailed: .red
        case .missingAccount, .noAccounts: AppColor.attention
        }
    }
}

#if DEBUG
#Preview("Changed") {
    SaveChangesBar(answer: nil, hasChanges: true, canSave: true, onSave: {}, onForget: {})
}

#Preview("Not saved") {
    SaveChangesBar(answer: .saveFailed, hasChanges: true, canSave: true, onSave: {}, onForget: {})
}

#Preview("No Account") {
    SaveChangesBar(answer: .missingAccount, hasChanges: true, canSave: false, onSave: {}, onForget: {})
}

#Preview("Not deleted, with no changes") {
    SaveChangesBar(answer: .deleteFailed, hasChanges: false, canSave: false, onSave: {}, onForget: {})
}

#Preview("Largest text") {
    SaveChangesBar(answer: .dayNotReached, hasChanges: true, canSave: true, onSave: {}, onForget: {})
        .dynamicTypeSize(.accessibility5)
}
#endif
