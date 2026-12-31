import CoreDomain
import CoreUI
import SwiftUI

/// The note of the Movement. However it is closed, the text stays.
struct NoteSheet: View {
    let model: any NoteEditing

    /// What the field holds. It can run ahead of the model, which refuses what does not fit.
    @State private var draft: String
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    static let refusal = "Caben \(Note.longestLength) caracteres. Lo último no entró."

    init(model: any NoteEditing) {
        self.model = model
        _draft = State(initialValue: model.noteText)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(text: $draft, prompt: Text(verbatim: "Menú con Ana"), axis: .vertical) {
                        Text(verbatim: "Nota")
                    }
                    .focused($isFocused)
                    .submitLabel(.done)
                } header: {
                    // Above the field: below it, a long note pushes the refusal off the screen.
                    if model.isNoteRefused {
                        Text(verbatim: Self.refusal)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .textCase(nil)
                    }
                }
            }
            .neutralTint()
            .navigationTitle(Text(verbatim: "Nota"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
        }
        .onAppear { isFocused = true }
        .onChange(of: draft, write)
        .onDisappear(perform: model.closeNote)
    }

    private func write() {
        // A field that grows downwards takes Return as a new line. Here it means "Listo".
        let text = Note.withoutTypedLineBreaks(draft, replacing: model.noteText)
        guard draft == text else {
            draft = text
            dismiss()
            return
        }
        model.changeNote(to: draft)
        guard draft != model.noteText else { return }
        draft = model.noteText
        AccessibilityNotification.Announcement(Self.refusal).post()
    }
}

#if DEBUG
import CoreTesting

private struct NotePreview: View {
    var note = ""
    var refusedText = ""

    var body: some View {
        NoteSheet(model: makeModel())
    }

    private func makeModel() -> AmountPadModel {
        let model = AmountPadModel(
            accounts: InMemoryAccountRepository(accounts: []),
            categories: InMemoryCategoryRepository(
                categories: [], clock: FixedClock(now: Date(timeIntervalSince1970: 1_797_350_400))),
            movements: InMemoryMovementRepository(),
            unsavedStore: UnsavedMovementStore(file: .temporaryDirectory.appending(path: UUID().uuidString)),
            clock: FixedClock(now: Date(timeIntervalSince1970: 1_797_350_400)),
            timeZone: .gmt
        )
        model.changeNote(to: note)
        if !refusedText.isEmpty { model.changeNote(to: refusedText) }
        return model
    }
}

#Preview("Empty") {
    NotePreview()
}

#Preview("With text") {
    NotePreview(note: "Menú con Ana")
}

#Preview("Refused, largest text") {
    NotePreview(note: "Menú con Ana", refusedText: String(repeating: "a", count: 121))
        .dynamicTypeSize(.accessibility5)
}
#endif
