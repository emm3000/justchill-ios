import CoreDomain
import CoreTransferable
import SwiftUI

extension View {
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
        // The system opens nothing from under a sheet, so of the page and its sheet only the one in front asks.
        isInFront && exports.asksForPlace(on: page)
    }
}

// The system can ask for the bytes away from the main actor.
private nonisolated struct CopyToPlace: Transferable {
    let file: ExportedFile

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.file.bytes }
    }
}
