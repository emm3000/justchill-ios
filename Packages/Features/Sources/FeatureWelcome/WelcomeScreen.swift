import CoreUI
import SwiftUI

/// The first page of a new install: what the app does, and the way to the first Spend or to a copy.
public struct WelcomeScreen: View {
    private static let shortestTapHeight: CGFloat = 44

    private let onStartNoting: () -> Void
    private let onOpenRestore: () -> Void

    public init(onStartNoting: @escaping () -> Void, onOpenRestore: @escaping () -> Void) {
        self.onStartNoting = onStartNoting
        self.onOpenRestore = onOpenRestore
    }

    public var body: some View {
        // Without enough room the drawing goes first, and then the page scrolls.
        ViewThatFits(in: .vertical) {
            page(hasDrawing: true)
            page(hasDrawing: false)
            ScrollView { page(hasDrawing: false) }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }

    private func page(hasDrawing: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)
            if hasDrawing {
                AppMark()
                    .accessibilityHidden(true)
                    .padding(.bottom, 24)
            }
            words
            Spacer(minLength: 32)
            actions
        }
        .padding([.horizontal, .bottom])
        .frame(maxWidth: .infinity)
    }

    private var words: some View {
        VStack(spacing: 12) {
            Text(verbatim: "JustChill")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text(verbatim: "Anota lo que gastas y relájate")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: "Escribe cuánto fue, toca en qué, y listo.")
                .foregroundStyle(.secondary)
        }
    }

    private var actions: some View {
        VStack(spacing: 8) {
            AccentButton("Anotar mi primer gasto", action: onStartNoting)
            Button(action: onOpenRestore) {
                Text(verbatim: "Ya tengo una copia")
                    .frame(maxWidth: .infinity, minHeight: Self.shortestTapHeight)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .neutralTint()
            Text(verbatim: "Sin cuenta ni anuncios. Funciona sin internet.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
        }
    }
}

#if DEBUG
#Preview("Dark") {
    WelcomeScreen(onStartNoting: {}, onOpenRestore: {})
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    WelcomeScreen(onStartNoting: {}, onOpenRestore: {})
        .preferredColorScheme(.light)
}

#Preview("Largest text") {
    WelcomeScreen(onStartNoting: {}, onOpenRestore: {})
        .dynamicTypeSize(.accessibility5)
}

#Preview("Smallest iPhone", traits: .fixedLayout(width: 375, height: 667)) {
    WelcomeScreen(onStartNoting: {}, onOpenRestore: {})
}

#Preview("Smallest iPhone, largest text", traits: .fixedLayout(width: 375, height: 667)) {
    WelcomeScreen(onStartNoting: {}, onOpenRestore: {})
        .dynamicTypeSize(.accessibility5)
}
#endif
