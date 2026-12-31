import CoreUI
import SwiftUI

/// "Guardar en un archivo": the full copy or the table for a spreadsheet.
struct ExportSheet: View {
    let exports: ExportModel
    let onSaveCopy: () -> Void
    let onShareTable: () -> Void
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SettingsRow(
                        title: "Copia completa", secondLine: "Para volver a traerla a JustChill",
                        hint: "Guardar la copia", onOpen: onSaveCopy)
                    SettingsRow(
                        title: "Tabla para Excel", secondLine: "Todos tus movimientos, en CSV",
                        hint: "Enviar la tabla", onOpen: onShareTable)
                } header: {
                    Text(verbatim: "Tú eliges dónde queda. No sale de tu teléfono si no lo envías.")
                        .font(.body)
                        .textCase(nil)
                } footer: {
                    if let answer = exports.answer(on: .settings) {
                        AnswerLine(text: answer.text)
                    }
                }
            }
            .navigationTitle(Text(verbatim: "Guardar en un archivo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton(onClose: onClose) }
        }
        .presentationDetents([.medium, .large])
        .readingAloud(exports.answer(on: .settings)?.text, count: exports.answersGiven)
    }
}

#if DEBUG
private struct ExportSheetPreview: View {
    var exports = PreviewCopies.exports()
    /// What the person does once the sheet is open.
    var act: (ExportModel) async -> Void = { _ in }

    var body: some View {
        Color.clear
            .sheet(isPresented: .constant(true)) {
                ExportSheet(
                    exports: exports, onSaveCopy: {}, onShareTable: { Task { await exports.shareTable() } }, onClose: {}
                )
            }
            .task { await act(exports) }
    }
}

#Preview("Usual text") {
    ExportSheetPreview()
}

#Preview("The table could not be made") {
    ExportSheetPreview(exports: PreviewCopies.exports(readFailure: .storageFailure)) { await $0.shareTable() }
}

#Preview("Another one is being made") {
    ExportSheetPreview(exports: PreviewCopies.exports(neverEnds: true)) { exports in
        Task { await exports.shareTable() }
        await Task.yield()
        await exports.shareTable()
    }
}

#Preview("The table could not be made, largest text") {
    ExportSheetPreview(exports: PreviewCopies.exports(readFailure: .storageFailure)) { await $0.shareTable() }
        .dynamicTypeSize(.accessibility5)
}
#endif
