import SwiftUI

extension View {
    /// Everything that "Guardar en un archivo" opens over Ajustes: its sheet, and the system's dialog or share sheet
    /// after it.
    func exporting(with exports: ExportModel, isSheetOpen: Binding<Bool>, onSaved: @escaping () -> Void) -> some View {
        modifier(ExportDialogs(exports: exports, isSheetOpen: isSheetOpen, onSaved: onSaved))
    }
}

private struct ExportDialogs: ViewModifier {
    let exports: ExportModel
    @Binding var isSheetOpen: Bool
    let onSaved: () -> Void

    /// The system opens nothing while the sheet is still closing.
    @State private var isSheetGone = true
    @State private var isSharing = false

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: Binding(get: { isSheetOpen }, set: { _ in if isSheetOpen { closeSheet() } })) {
                isSheetGone = true
            } content: {
                ExportSheet(
                    exports: exports, onSaveCopy: saveCopy, onShareTable: { Task { await exports.shareTable() } },
                    onClose: closeSheet)
            }
            .onChange(of: isSheetOpen) {
                if isSheetOpen { isSheetGone = false }
            }
            .choosingPlace(for: exports, on: .settings, isInFront: isSheetGone)
            .onChange(of: exports.tableToShare) {
                if exports.tableToShare != nil { isSheetOpen = false }
            }
            .onChange(of: shouldShare) { isSharing = shouldShare }
            .sheet(isPresented: $isSharing, onDismiss: exports.shared) {
                if let table = exports.tableToShare {
                    ShareSheet(file: table, onClose: exports.shared)
                        .presentationDetents([.medium, .large])
                }
            }
            .onDisappear { exports.pageLeft(.settings) }
    }

    private var shouldShare: Bool {
        isSheetGone && exports.tableToShare != nil
    }

    /// By hand. What the sheet said goes with it.
    private func closeSheet() {
        isSheetOpen = false
        exports.forgetAnswer()
    }

    private func saveCopy() {
        guard exports.allowOpening(on: .settings) else { return }
        isSheetOpen = false
        Task {
            if await exports.saveCopy() { onSaved() }
        }
    }
}
