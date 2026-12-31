import CoreUI
import SwiftUI

/// Under a form: its main action, and over it why the last try wrote nothing.
struct SaveBar: View {
    /// Nil when there is nothing to say here.
    let answer: String?
    let title: String
    let canSave: Bool
    let onSave: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if let answer {
                AnswerLine(text: answer)
                    .font(.headline)
            }
            AccentButton(title, action: onSave)
                .disabled(!canSave)
        }
        .padding()
        .background(.bar)
    }
}

#if DEBUG
#Preview("Can be saved") {
    SaveBar(answer: nil, title: "Guardar cambios", canSave: true) {}
}

#Preview("Not saved") {
    SaveBar(answer: "No se guardó. Prueba otra vez", title: "Guardar cambios", canSave: true) {}
}

#Preview("Nothing to save, largest text") {
    SaveBar(answer: nil, title: "Escribe un nombre", canSave: false) {}
        .dynamicTypeSize(.accessibility5)
}
#endif
