import SwiftUI

/// Under a page that edits: what the last try answered, and what to do with the changes.
public struct SaveChangesBar: View {
    private let answer: PadLine?
    private let hasChanges: Bool
    private let canSave: Bool
    private let onSave: () -> Void
    private let onForget: () -> Void

    /// `answer` says why nothing was written, or what is missing to write it.
    public init(
        answer: PadLine?,
        hasChanges: Bool,
        canSave: Bool,
        onSave: @escaping () -> Void,
        onForget: @escaping () -> Void
    ) {
        self.answer = answer
        self.hasChanges = hasChanges
        self.canSave = canSave
        self.onSave = onSave
        self.onForget = onForget
    }

    public var body: some View {
        VStack(spacing: 12) {
            answer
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

#if DEBUG
private struct SaveChangesBarSample: View {
    var answer: PadLine?
    var hasChanges = true
    var canSave = true

    var body: some View {
        SaveChangesBar(answer: answer, hasChanges: hasChanges, canSave: canSave, onSave: {}, onForget: {})
    }
}

#Preview("Changed") {
    SaveChangesBarSample()
}

#Preview("Not saved") {
    SaveChangesBarSample(answer: PadLine("No se guardó. Prueba otra vez", tone: .failure))
}

#Preview("Something is missing") {
    SaveChangesBarSample(answer: PadLine("Elige una cuenta primero", tone: .attention), canSave: false)
}

#Preview("Not deleted, with no changes") {
    SaveChangesBarSample(answer: PadLine("No se borró. Prueba otra vez", tone: .failure), hasChanges: false)
}

#Preview("Largest text") {
    SaveChangesBarSample(answer: PadLine("Ese día aún no llega. Elige otro", tone: .failure))
        .dynamicTypeSize(.accessibility5)
}
#endif
