import CoreUI
import SwiftUI

struct CategoryDeletionSheet: View {
    let name: String
    let movements: Int?
    let answer: String?
    let isDeleting: Bool
    let onDelete: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: "¿Borrar «\(name)»?")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: DeletionText(movements: movements).text)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .padding(.top)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { buttons }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(isDeleting)
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            if let answer {
                AnswerLine(text: answer)
                    .font(.headline)
            }
            Button(role: .destructive, action: onDelete) {
                Text(verbatim: "Borrar categoría")
                    .frame(maxWidth: .infinity)
            }
            .tint(.red)
            Button(role: .cancel, action: onCancel) {
                Text(verbatim: "Cancelar")
                    .frame(maxWidth: .infinity)
            }
            .neutralTint()
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .disabled(isDeleting)
        .padding()
    }
}

#if DEBUG
private struct DeletionPreview: View {
    var name = "Comida"
    var movements: Int? = 142
    var answer: String?
    var isDeleting = false

    var body: some View {
        Color.clear.sheet(isPresented: .constant(true)) {
            CategoryDeletionSheet(
                name: name, movements: movements, answer: answer, isDeleting: isDeleting, onDelete: {}, onCancel: {})
        }
    }
}

#Preview("With Movements") {
    DeletionPreview()
}

#Preview("With none") {
    DeletionPreview(movements: 0)
}

#Preview("Could not be counted") {
    DeletionPreview(movements: nil)
}

#Preview("Deleting") {
    DeletionPreview(isDeleting: true)
}

#Preview("Not deleted") {
    DeletionPreview(answer: "No se borró. Prueba otra vez")
}

#Preview("Very long name, largest text") {
    DeletionPreview(name: PreviewCategories.longName.name, movements: nil, answer: "No se borró. Prueba otra vez")
        .dynamicTypeSize(.accessibility5)
}
#endif
