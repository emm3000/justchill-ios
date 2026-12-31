import SwiftUI

public struct WaitIndicator: View {
    private static let noticeableWait = Duration.milliseconds(300)

    @State private var isNoticeable = false

    public init() {}

    public var body: some View {
        ProgressView()
            .accessibilityLabel(Text(verbatim: "Cargando"))
            .opacity(isNoticeable ? 1 : 0)
            .task {
                try? await Task.sleep(for: Self.noticeableWait)
                isNoticeable = !Task.isCancelled
            }
    }
}

#if DEBUG
#Preview {
    WaitIndicator()
}
#endif
