import SwiftUI

/// "Reintentar", beside the news that something could not be read.
public struct RetryButton: View {
    private let onRetry: () -> Void

    public init(onRetry: @escaping () -> Void) {
        self.onRetry = onRetry
    }

    public var body: some View {
        Button("Reintentar", action: onRetry)
            .buttonStyle(.bordered)
            // The regular size is less than the 44 points a tap needs.
            .controlSize(.large)
            .neutralTint()
    }
}
