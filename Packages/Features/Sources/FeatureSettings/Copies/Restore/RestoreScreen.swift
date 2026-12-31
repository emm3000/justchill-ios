import CoreDomain
import CoreUI
import SwiftUI

/// "Traer una copia": the file to bring back, why it was refused, and the question before everything is replaced.
public struct RestoreScreen: View {
    /// What is open over the page.
    private enum OpenSheet: Identifiable {
        case refusal(SnapshotRefusal)
        case question(RestoreQuestion)

        /// The same while the question changes, so that its sheet stays.
        var id: Bool {
            switch self {
            case .refusal: false
            case .question: true
            }
        }

        init?(_ phase: RestoreModel.Phase) {
            switch phase {
            case .refused(let refusal): self = .refusal(refusal)
            case .asking(let question): self = .question(question)
            case .idle, .reading, .landing, .restored: return nil
            }
        }
    }

    @State private var model: RestoreModel
    @State private var isChoosingFile = false
    /// The system opens nothing while a sheet is still closing.
    @State private var isSheetGone = true
    @State private var wantsAnotherFile = false

    private let onRestored: (RestoredCopy) -> Void
    private let onCopySaved: () -> Void

    /// `onRestored` is called once the ledger was replaced, and has to leave every page. `onCopySaved` is called when
    /// a copy was saved after its question was closed.
    public init(
        model: RestoreModel,
        onRestored: @escaping (RestoredCopy) -> Void,
        onCopySaved: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.onRestored = onRestored
        self.onCopySaved = onCopySaved
    }

    public var body: some View {
        List {
            Section {
                SettingsRow(
                    title: "Desde un archivo", secondLine: model.secondLine, hint: "Elegir el archivo",
                    onOpen: chooseFile
                )
                .disabled(model.isBringing)
                // Any file: what it is comes from its content.
                .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [.item], onCompletion: bring)
            } header: {
                Text(verbatim: "Tus movimientos vuelven tal como los dejaste.")
                    .font(.body)
                    .textCase(nil)
            } footer: {
                if let answer = model.answer {
                    AnswerLine(text: answer.text)
                }
            }
        }
        .navigationTitle(Text(verbatim: "Traer una copia"))
        .sheet(item: openSheet, onDismiss: sheetClosed, content: contents)
        .onChange(of: openSheet.wrappedValue == nil) { _, isClosed in
            if !isClosed { isSheetGone = false }
        }
        .choosingPlace(for: model.exports, on: .restore, isInFront: isSheetGone)
        .readingAloud(model.answer?.text, count: model.answersGiven)
        .onAppear(perform: model.pageOpened)
        .onDisappear(perform: model.pageLeft)
    }

    private var openSheet: Binding<OpenSheet?> {
        Binding(get: { OpenSheet(model.phase) }, set: { if $0 == nil { model.close() } })
    }

    @ViewBuilder
    private func contents(of sheet: OpenSheet) -> some View {
        switch sheet {
        case .refusal(let refusal):
            RefusalSheet(refusal: refusal) {
                wantsAnotherFile = true
                model.close()
            } onCancel: {
                model.close()
            }
        case .question(let question):
            RestoreQuestionSheet(
                question: question, sides: model.sides, onReplace: replace, onSaveFirst: saveFirst,
                onCancel: model.close
            )
            // Closed while the copy is made, it still shows for a moment.
            .choosingPlace(for: model.exports, on: .restore, isInFront: model.question != nil)
        }
    }

    private func sheetClosed() {
        isSheetGone = true
        guard wantsAnotherFile else { return }
        wantsAnotherFile = false
        chooseFile()
    }

    private func chooseFile() {
        isChoosingFile = model.chooseFile()
    }

    private func bring(_ picked: Result<URL, any Error>) {
        switch picked {
        case .success(let file):
            Task {
                if let restored = await model.bring(from: file) { onRestored(restored) }
            }
        case .failure: model.fileNotGiven()
        }
    }

    private func replace() {
        Task {
            if let restored = await model.replace() { onRestored(restored) }
        }
    }

    private func saveFirst() {
        Task {
            if await model.saveFirst() { onCopySaved() }
        }
    }
}

#if DEBUG
private struct RestorePreview: View {
    let model: RestoreModel

    var body: some View {
        NavigationStack {
            RestoreScreen(model: model, onRestored: { _ in }, onCopySaved: {})
        }
        .task { _ = await model.bring(from: PreviewCopies.pickedFile) }
    }
}

#Preview("Nothing chosen") {
    NavigationStack {
        RestoreScreen(model: PreviewCopies.model(), onRestored: { _ in }, onCopySaved: {})
    }
}

#Preview("Reading the file") {
    RestorePreview(model: PreviewCopies.model(neverEnds: true))
}

#Preview("Not brought") {
    RestorePreview(model: PreviewCopies.model(readFailure: .storageFailure))
}

#Preview("Refused") {
    RestorePreview(model: PreviewCopies.model(refusal: .damaged))
}

#Preview("Asking") {
    RestorePreview(model: PreviewCopies.model())
}

#Preview("Not brought, largest text") {
    RestorePreview(model: PreviewCopies.model(readFailure: .storageFailure))
        .dynamicTypeSize(.accessibility5)
}
#endif
