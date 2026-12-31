import SwiftUI

extension View {
    /// While `holdsBack`, every way back of a pushed page, a swipe included, calls `onLeave` instead of leaving.
    func askingBeforeLeaving(holdsBack: Bool, acceptsTaps: Bool, onLeave: @escaping () -> Void) -> some View {
        modifier(AskingBeforeLeaving(holdsBack: holdsBack, acceptsTaps: acceptsTaps, onLeave: onLeave))
    }
}

private struct AskingBeforeLeaving: ViewModifier {
    private static let shortestSwipeBack: CGFloat = 80

    let holdsBack: Bool
    let acceptsTaps: Bool
    let onLeave: () -> Void

    func body(content: Content) -> some View {
        content
            // No modifier asks before a page is popped, so meanwhile the page has its own way back.
            .navigationBarBackButtonHidden(holdsBack)
            .toolbar {
                if holdsBack {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Atrás", systemImage: "chevron.backward", action: onLeave)
                            .disabled(!acceptsTaps)
                    }
                }
            }
            // Hiding the system's back button takes its swipe away too, and a swipe also has to ask.
            .simultaneousGesture(DragGesture().onEnded(leaveOnSwipe), isEnabled: holdsBack)
            .accessibilityAction(.escape, onLeave)
    }

    private func leaveOnSwipe(_ swipe: DragGesture.Value) {
        let isSideways = swipe.translation.width > 2 * abs(swipe.translation.height)
        guard swipe.translation.width > Self.shortestSwipeBack, isSideways else { return }
        onLeave()
    }
}
