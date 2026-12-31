import SwiftUI

/// "Cerrar", in the bar of whatever opens over a screen.
struct CloseButton: ToolbarContent {
    let onClose: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cerrar", systemImage: "xmark", role: .close, action: onClose)
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        List {}
            .toolbar { CloseButton {} }
    }
}
#endif
