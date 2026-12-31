import CoreUI
import SwiftUI

/// Offers a limit to who never had one.
struct LimitOfferCard: View {
    let onSet: () -> Void
    let onDecline: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "¿Quieres saber cuánto te queda?")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: "Ponle un límite al mes. No bloquea nada ni te manda avisos.")
                    .foregroundStyle(.secondary)
            }
            // With large text they go one under the other.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { buttons }
                VStack(alignment: .leading, spacing: 8) { buttons }
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var buttons: some View {
        Button("Poner un límite", action: onSet)
            .buttonStyle(.bordered)
            // The regular size is less than the 44 points a tap needs.
            .controlSize(.large)
            .neutralTint()
        Button("Ahora no", action: onDecline)
            .buttonStyle(.borderless)
            .controlSize(.large)
            .neutralTint()
    }
}

#if DEBUG
#Preview("Usual text") {
    List { LimitOfferCard(onSet: {}, onDecline: {}) }
}

#Preview("Largest text") {
    List { LimitOfferCard(onSet: {}, onDecline: {}) }
        .dynamicTypeSize(.accessibility5)
}
#endif
