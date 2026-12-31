import SwiftUI

/// "Reintentar", beside the news that something could not be read.
struct RetryButton: View {
    let onRetry: () -> Void

    var body: some View {
        Button("Reintentar", action: onRetry)
            .buttonStyle(.bordered)
            // The regular size is less than the 44 points a tap needs.
            .controlSize(.large)
            // The system's blue is not one of the app's colours.
            .tint(.primary)
    }
}
