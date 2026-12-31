import SwiftUI

/// Over what was read before, when it could not be read again.
public struct OutdatedNotice: View {
    private let detail: String
    private let onRetry: () -> Void

    /// `detail` says what it is: "No pudimos volver a leer tus movimientos."
    public init(_ detail: String, onRetry: @escaping () -> Void) {
        self.detail = detail
        self.onRetry = onRetry
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Label("Puede que falte lo último", systemImage: "exclamationmark.triangle")
                    .font(.headline)
                Text(verbatim: detail)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            RetryButton(onRetry: onRetry)
        }
    }
}
