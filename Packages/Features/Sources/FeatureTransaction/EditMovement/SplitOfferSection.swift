import CoreUI
import SwiftUI

struct SplitOfferSection: View {
    let offer: SplitOffer
    let isEnabled: Bool
    let onSplit: () -> Void

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "¿Pagaste por todos?")
                    .font(.headline)
                Text(verbatim: offer.text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            Button("Repartir", action: onSplit)
                .disabled(!isEnabled)
        }
    }
}

#if DEBUG
#Preview("Usual text") {
    List {
        SplitOfferSection(offer: .ready, isEnabled: true) {}
        SplitOfferSection(offer: .afterSaving, isEnabled: false) {}
    }
    .neutralTint()
}

#Preview("Largest text") {
    List {
        SplitOfferSection(offer: .ready, isEnabled: true) {}
        SplitOfferSection(offer: .afterSaving, isEnabled: false) {}
    }
    .neutralTint()
    .dynamicTypeSize(.accessibility5)
}
#endif
