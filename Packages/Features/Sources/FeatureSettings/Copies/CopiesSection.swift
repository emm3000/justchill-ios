import CoreUI
import SwiftUI

struct CopiesSection: View {
    let exports: ExportModel
    let answer: String?
    let onOpenExport: () -> Void
    let onOpenRestore: () -> Void

    var body: some View {
        Section {
            SettingsRow(
                title: "Guardar en un archivo", secondLine: exports.secondLine, hint: "Elegir qué guardar",
                onOpen: onOpenExport)
            SettingsRow(
                title: "Traer una copia", secondLine: "Desde un archivo que guardaste",
                hint: "Buscar una copia en un archivo", onOpen: onOpenRestore
            )
            // Replacing the ledger before its file is whole could lose it.
            .disabled(!exports.acceptsTaps)
        } header: {
            SectionHeader(title: "Tus datos")
        } footer: {
            if let answer {
                AnswerLine(text: answer)
            }
        }
    }
}
