import CoreDomain
import CoreUI
import FeatureTransaction
import SwiftUI

struct RootView: View {
    private static let timeToReadMessage = Duration.seconds(4)

    let container: AppContainer

    @State private var isPadOpen: Bool
    @State private var lastSaved: Movement?
    /// What the last save says, while it is on screen.
    @State private var savedText: String?

    /// The pad opens by itself when the app closed with it open.
    init(container: AppContainer) {
        self.container = container
        _isPadOpen = State(initialValue: !container.unsavedStore.isEmpty)
    }

    var body: some View {
        NavigationStack {
            HomeScreen(model: container.makeHomeModel(), isCovered: isPadOpen, lastSaved: lastSaved)
                .safeAreaInset(edge: .bottom) { messageAndButton }
        }
        .sheet(isPresented: $isPadOpen, onDismiss: announceSave) {
            AmountPadScreen(model: container.makeAmountPadModel()) { movement, category in
                lastSaved = movement
                savedText = SavedText(movement, in: category).text
                isPadOpen = false
            }
        }
    }

    private var messageAndButton: some View {
        VStack(spacing: 12) {
            if let savedText {
                Text(verbatim: savedText)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.regularMaterial, in: .rect(cornerRadius: 12))
                    .transition(.opacity)
            }
            Button(action: openPad) {
                Text(verbatim: "Anotar")
                    .font(.headline)
                    .foregroundStyle(AppColor.onAccent)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(AppColor.accent)
            .accessibilityLabel(Text(verbatim: "Anotar movimiento"))
        }
        .padding()
        .animation(.default, value: savedText)
        .task(id: savedText) { await hideMessageOnceRead() }
    }

    private func openPad() {
        savedText = nil
        isPadOpen = true
    }

    /// Said once the pad is gone, because closing it cuts off what VoiceOver is saying.
    private func announceSave() {
        guard let savedText else { return }
        AccessibilityNotification.Announcement(savedText).post()
    }

    private func hideMessageOnceRead() async {
        guard savedText != nil else { return }
        try? await Task.sleep(for: Self.timeToReadMessage)
        guard !Task.isCancelled else { return }
        savedText = nil
    }
}
