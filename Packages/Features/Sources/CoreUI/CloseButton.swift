import SwiftUI

/// "Cerrar", in the bar of whatever opens over a screen.
public struct CloseButton: ToolbarContent {
    private let onClose: () -> Void

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    public var body: some ToolbarContent {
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
