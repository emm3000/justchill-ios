import SwiftUI

/// The messages on screen: what can be taken back, and above it one with no button, which does not move it.
public struct MessageLines: View {
    private let offer: MessageModel.Offer?
    private let notice: MessageModel.Notice?
    private let onUndo: () -> Void
    private let onDismiss: () -> Void

    public init(
        offer: MessageModel.Offer?,
        notice: MessageModel.Notice?,
        onUndo: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.offer = offer
        self.notice = notice
        self.onUndo = onUndo
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(spacing: 8) {
            if let notice {
                Text(verbatim: notice.text)
                    .messageCard()
            }
            if let offer {
                OfferLine(text: offer.shownText, onUndo: onUndo)
                    .messageCard()
                    .accessibilityElement(children: .combine)
                    .accessibilityAction(named: Text(verbatim: "Descartar"), onDismiss)
            }
        }
        .animation(.default, value: offer)
        .animation(.default, value: notice)
    }
}

private struct OfferLine: View {
    let text: String
    let onUndo: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { content }
            VStack(spacing: 8) { content }
        }
    }

    @ViewBuilder
    private var content: some View {
        Text(verbatim: text)
        Button(action: onUndo) {
            Text(verbatim: "Deshacer")
                .fontWeight(.semibold)
        }
        .buttonStyle(.bordered)
        // The regular size is less than the 44 points a tap needs.
        .controlSize(.large)
        .neutralTint()
    }
}

extension View {
    fileprivate func messageCard() -> some View {
        padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.regularMaterial, in: .rect(cornerRadius: 12))
            .padding([.horizontal, .top])
            .transition(.opacity)
    }
}

#if DEBUG
private struct MessageLinesPreview: View {
    var offer: MessageModel.Offer?
    var notice: MessageModel.Notice?

    var body: some View {
        MessageLines(offer: offer, notice: notice, onUndo: {}, onDismiss: {})
    }
}

private let savedOffer = MessageModel.Offer(id: 1, text: "Guardaste S/\u{00A0}18.00 en Comida")

#Preview("Offered") {
    MessageLinesPreview(offer: savedOffer)
}

#Preview("Failed, to try again") {
    MessageLinesPreview(offer: MessageModel.Offer(id: 1, text: "", hasFailed: true))
}

#Preview("No button") {
    MessageLinesPreview(notice: .undoFailed)
}

#Preview("Both") {
    MessageLinesPreview(offer: savedOffer, notice: .done("Cambios guardados"))
}

#Preview("Both, largest text") {
    ScrollView {
        MessageLinesPreview(offer: savedOffer, notice: .undoFailed)
    }
    .dynamicTypeSize(.accessibility5)
}
#endif
