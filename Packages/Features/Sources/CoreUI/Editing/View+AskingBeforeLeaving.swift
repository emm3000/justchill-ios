import SwiftUI

extension View {
    /// On a pushed page that edits: with changes, every way back asks first, a swipe and the VoiceOver escape included.
    /// While it does not accept taps, because it saves or deletes, leaving waits.
    public func askingBeforeLeaving(hasChanges: Bool, acceptsTaps: Bool, lossWarning: String) -> some View {
        modifier(AskingBeforeLeaving(hasChanges: hasChanges, acceptsTaps: acceptsTaps, lossWarning: lossWarning))
    }
}

private struct AskingBeforeLeaving: ViewModifier {
    private static let shortestSwipeBack: CGFloat = 80

    let hasChanges: Bool
    let acceptsTaps: Bool
    let lossWarning: String

    @State private var isAsking = false
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            // `dismissalConfirmationDialog` asks before a window closes. No other modifier asks before a page is popped,
            // so while there is something to ask the page has its own way back.
            .navigationBarBackButtonHidden(holdsBack)
            .toolbar {
                if holdsBack {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Atrás", systemImage: "chevron.backward", action: leave)
                            .disabled(!acceptsTaps)
                    }
                }
            }
            // Hiding the system's back button takes its swipe away too, and a swipe also has to ask.
            .simultaneousGesture(DragGesture().onEnded(leaveOnSwipe), isEnabled: holdsBack)
            .accessibilityAction(.escape, leave)
            .confirmationDialog("¿Salir sin guardar?", isPresented: $isAsking, titleVisibility: .visible) {
                Button("Salir sin guardar", role: .destructive) { dismiss() }
                Button("Seguir editando", role: .cancel) {}
            } message: {
                Text(verbatim: lossWarning)
            }
            // What was edited can be deleted elsewhere while it asks.
            .onChange(of: hasChanges) { if !hasChanges { isAsking = false } }
    }

    private var holdsBack: Bool {
        hasChanges || !acceptsTaps
    }

    private func leave() {
        guard acceptsTaps else { return }
        if hasChanges {
            isAsking = true
        } else {
            dismiss()
        }
    }

    private func leaveOnSwipe(_ swipe: DragGesture.Value) {
        let isSideways = swipe.translation.width > 2 * abs(swipe.translation.height)
        guard swipe.translation.width > Self.shortestSwipeBack, isSideways else { return }
        leave()
    }
}

#if DEBUG
private struct AskingBeforeLeavingSample: View {
    @State private var hasChanges = true

    var body: some View {
        NavigationStack(path: .constant([1])) {
            Color.clear
                .navigationDestination(for: Int.self) { _ in
                    Toggle("Con cambios", isOn: $hasChanges)
                        .padding()
                        .askingBeforeLeaving(
                            hasChanges: hasChanges, acceptsTaps: true,
                            lossWarning: "Se pierde lo que cambiaste en esta deuda.")
                }
        }
    }
}

#Preview("With changes") {
    AskingBeforeLeavingSample()
}
#endif
