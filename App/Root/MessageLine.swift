import SwiftUI

/// What the last save or delete says. It leaves by itself once there was time to read it.
struct MessageLine: View {
    private static let timeToRead = Duration.seconds(4)

    @Binding var message: String?

    var body: some View {
        // The stack is there without a message too, so that its arrival is animated.
        VStack {
            if let message {
                Text(verbatim: message)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.regularMaterial, in: .rect(cornerRadius: 12))
                    .padding([.horizontal, .top])
                    .transition(.opacity)
            }
        }
        .animation(.default, value: message)
        .task(id: message) { await hideOnceRead() }
    }

    /// Said once what was open is gone, because closing it cuts off what VoiceOver is saying.
    static func announce(_ message: String?) {
        guard let message else { return }
        AccessibilityNotification.Announcement(message).post()
    }

    private func hideOnceRead() async {
        guard message != nil else { return }
        try? await Task.sleep(for: Self.timeToRead)
        guard !Task.isCancelled else { return }
        message = nil
    }
}

#if DEBUG
#Preview {
    @Previewable @State var message: String? = "Guardaste S/\u{00A0}18.00 en Comida"
    MessageLine(message: $message)
}
#endif
