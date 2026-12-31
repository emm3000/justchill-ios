import CoreDomain
import SwiftUI

public struct NoteSheet: View {
    private let model: any NoteEditing

    // Not the text of the model, which refuses what does not fit: the field can run ahead of it.
    @State private var draft: String
    @State private var isDone = false
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private static let refusal = "Caben \(Note.longestLength) caracteres. Lo último no entró."

    public init(model: any NoteEditing) {
        self.model = model
        _draft = State(initialValue: model.noteText)
    }

    public var body: some View {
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
                    Button("Listo") {
                        isDone = true
                        dismiss()
                    }
                }
            }
        }
        .onAppear { isFocused = true }
        .onChange(of: draft, write)
        .onDisappear(perform: model.closeNote)
    }

    private func write() {
        // As the keyboard leaves it corrects the last word, which nobody would see before it is stored.
        guard !isDone else { return }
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
private final class PreviewNote: NoteEditing {
    let noteText: String
    let isNoteRefused: Bool

    init(_ noteText: String, isRefused: Bool) {
        self.noteText = noteText
        isNoteRefused = isRefused
    }

    func changeNote(to text: String) {}
    func closeNote() {}
}

private struct NotePreview: View {
    var note = ""
    var isRefused = false

    var body: some View {
        NoteSheet(model: PreviewNote(note, isRefused: isRefused))
    }
}

#Preview("Empty") {
    NotePreview()
}

#Preview("With text") {
    NotePreview(note: "Menú con Ana")
}

#Preview("Refused, largest text") {
    NotePreview(note: "Menú con Ana", isRefused: true)
        .dynamicTypeSize(.accessibility5)
}
#endif
