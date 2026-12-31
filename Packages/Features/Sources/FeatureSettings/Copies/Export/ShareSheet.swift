import SwiftUI
import UIKit

/// The system's share sheet. `ShareLink` only opens with a tap on itself, and the table is made after the tap.
struct ShareSheet: UIViewControllerRepresentable {
    let file: URL
    let onClose: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in onClose() }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
