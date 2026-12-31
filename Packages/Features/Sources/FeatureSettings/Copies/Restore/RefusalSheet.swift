import CoreDomain
import CoreUI
import SwiftUI

/// Why a file was refused, and the way to choose another one.
struct RefusalSheet: View {
    let refusal: SnapshotRefusal
    let onChooseAnother: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: refusal.title)
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: refusal.text)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .padding(.top)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { buttons }
        .presentationDetents([.medium, .large])
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            AccentButton("Elegir otro archivo", action: onChooseAnother)
            Button(role: .cancel, action: onCancel) {
                Text(verbatim: "Cancelar")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .neutralTint()
        }
        .padding()
    }
}

#if DEBUG
private struct RefusalPreview: View {
    let refusal: SnapshotRefusal

    var body: some View {
        Color.clear.sheet(isPresented: .constant(true)) {
            RefusalSheet(refusal: refusal, onChooseAnother: {}, onCancel: {})
        }
    }
}

#Preview("Cannot be opened") { RefusalPreview(refusal: .cannotBeOpened) }

#Preview("Too large") { RefusalPreview(refusal: .tooLarge) }

#Preview("Empty") { RefusalPreview(refusal: .empty) }

#Preview("Not a copy") { RefusalPreview(refusal: .notSnapshot) }

#Preview("Damaged") { RefusalPreview(refusal: .damaged) }

#Preview("From a newer app") { RefusalPreview(refusal: .fromNewerApp) }

#Preview("From an older app, largest text") {
    RefusalPreview(refusal: .fromOlderApp)
        .dynamicTypeSize(.accessibility5)
}
#endif
