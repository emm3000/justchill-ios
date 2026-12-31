import CoreUI
import SwiftUI

/// "Tus datos" in Ajustes: saving a copy and bringing one back.
struct CopiesSection: View {
    let exports: ExportModel
    /// Nil too while the sheet that is over the page says it.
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
