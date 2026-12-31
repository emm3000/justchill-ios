import CoreDomain
import CoreTransferable
import SwiftUI

extension View {
    /// Opens the system's dialog that asks where a full copy goes, once the one that `page` asked for is made. Of the
    /// page and its sheet only the one in front has it: the system opens nothing from under a sheet.
    func choosingPlace(for exports: ExportModel, on page: CopiesPage, isInFront: Bool) -> some View {
        modifier(PlaceDialog(exports: exports, page: page, isInFront: isInFront))
    }
}

private struct PlaceDialog: ViewModifier {
    let exports: ExportModel
    let page: CopiesPage
    let isInFront: Bool

    @State private var isOpen = false

    func body(content: Content) -> some View {
        content
            .onChange(of: shouldOpen, initial: true) { isOpen = shouldOpen }
            .fileExporter(
                isPresented: $isOpen,
                item: exports.fileToPlace.map(CopyToPlace.init),
                contentTypes: [.json],
                defaultFilename: exports.fileToPlace?.name
            ) { result in
                switch result {
                case .success: exports.placed(.saved)
                case .failure: exports.placed(.failed)
                }
            } onCancellation: {
                exports.placed(.cancelled)
            }
    }

    private var shouldOpen: Bool {
        isInFront && exports.asksForPlace(on: page)
    }
}

/// The system can ask for the bytes away from the main actor.
private nonisolated struct CopyToPlace: Transferable {
    let file: ExportedFile

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.file.bytes }
    }
}
