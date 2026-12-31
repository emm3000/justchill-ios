import SwiftUI

/// In place of what a screen shows, when it could not be read.
public struct CouldNotReadView: View {
    private let title: String
    private let onRetry: () -> Void

    /// `title` says what it is: "No pudimos leer tus movimientos".
    public init(_ title: String, onRetry: @escaping () -> Void) {
        self.title = title
        self.onRetry = onRetry
    }

    public var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: "exclamationmark.triangle")
        } description: {
            Text(verbatim: "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla.")
        } actions: {
            RetryButton(onRetry: onRetry)
        }
    }
}

#if DEBUG
#Preview("Usual text") {
    CouldNotReadView("No pudimos leer tus movimientos") {}
}

#Preview("Largest text") {
    CouldNotReadView("No pudimos leer tus movimientos") {}
        .dynamicTypeSize(.accessibility5)
}
#endif
