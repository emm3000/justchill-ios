import SwiftUI

/// Over a Month that was read before, when it could not be read again.
struct OutdatedNotice: View {
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Label("Puede que falte lo último", systemImage: "exclamationmark.triangle")
                    .font(.headline)
                Text(verbatim: "No pudimos volver a leer tus movimientos.")
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            RetryButton(onRetry: onRetry)
        }
    }
}
